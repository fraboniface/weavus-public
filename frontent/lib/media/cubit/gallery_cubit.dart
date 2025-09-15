import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'package:app/media/media.dart';

part 'gallery_state.dart';

class GalleryCubit extends Cubit<GalleryState> {
  GalleryCubit(
      {required this.eventId, required MediaRepository mediaRepository})
      : _mediaRepository = mediaRepository,
        super(GalleryInitial()) {
    _uploadSubscription = _mediaRepository.progressStream.listen((event) {
      emit(MediaUploadProgress());
    });
  }

  void toggleChatFilter() {
    emit(GalleryState(
        showGallery: state.showGallery, showChat: !state.showChat));
  }

  void toggleGalleryFilter() {
    emit(GalleryState(
        showGallery: !state.showGallery, showChat: state.showChat));
  }

  Future<String?> downloadMedia(Media media, String eventTitle) async {
    final fileName =
        await _getFileName(eventTitle, media.takenAt, media.extension);
    final tempDir = await getTemporaryDirectory();
    final tempPath = '${tempDir.path}/$fileName';

    final dio = Dio();
    await dio.download(
      (media.original ?? media.light)!.url,
      tempPath,
      onReceiveProgress: (count, total) => emit(MediaDownloadProgress(
          mediaId: media.id, downloadProgress: count / total)),
    );

    final res = await saveToGallery(tempPath, fileName);
    if (res['isSuccess']) {
      emit(MediaDownloadComplete(mediaId: media.id));
      return res['filePath'];
    } else {
      addError(res['errorMessage']);
      emit(MediaDownloadError(mediaId: media.id));
      return null;
    }
  }

  void shareMultipleMedia(
      {required String eventPublicId,
      required List<XFile> files,
      required String notificationTitle,
      required String notificationBody}) async {
    FlutterForegroundTask.startService(
      notificationTitle: notificationTitle,
      notificationText: notificationBody,
      notificationIcon: const NotificationIconData(
        resType: ResourceType.drawable,
        resPrefix: ResourcePrefix.img,
        name: 'icon_colored',
      ),
    );

    List<int> mediaIds = [];

    // We allow for a number of parallel compressions and uploads to speed things up
    int maxConcurrentCompressions = 2;
    int maxConcurrentUploads = 2;
    List<Future> compressionTasks = [];
    List<Future> uploadTasks = [];

    for (var file in files) {
      emit(MediaUploadProgress());
      if (compressionTasks.length >= maxConcurrentCompressions) {
        // max reached, wait before starting processing
        await Future.any(compressionTasks);
      }

      var compressionTask = fileToMediaVersions(file).then((record) async {
        if (uploadTasks.length >= maxConcurrentUploads) {
          // max reached, wait before starting upload
          await Future.any(uploadTasks);
        }
        var uploadTask = _shareMedia(
                eventPublicId: eventPublicId,
                versions: record.versions,
                takenAt: record.takenAt,
                mediaType: record.mediaType)
            .then((int? id) {
          if (id != null) {
            mediaIds.add(id);
          }
        });
        uploadTasks.add(uploadTask);
        uploadTask.onError((_, __) {
          uploadTasks.remove(uploadTask);
        }).whenComplete(() => compressionTasks.remove(uploadTask));
        return uploadTask;
      });
      compressionTasks.add(compressionTask);
      compressionTask.onError((_, __) {
        compressionTasks.remove(compressionTask);
      }).whenComplete(() => compressionTasks.remove(compressionTask));
    }

    try {
      await Future.wait(compressionTasks);
      await Future.wait(uploadTasks);
    } on InvalidFileTypeException {
      emit(MediaInvalidFileType());
    } on VideoTooLongException {
      emit(MediaVideoTooLong());
    }

    _mediaRepository.triggerNotification(eventId: eventId, mediaIds: mediaIds);

    FlutterForegroundTask.stopService();

    if (!isClosed) {
      emit(MediaUploadComplete());
    }
  }

  void deleteMedia(int mediaId) async {
    final result = await _mediaRepository.deleteMedia(mediaId);
    await result.when((success) async {
      emit(MediaDeleted(mediaId: mediaId));
    }, (error) async {
      addError(error);
      emit(MediaDeleteFailed(mediaId: mediaId));
    });
  }

  Future<int?> _shareMedia({
    required List<MediaVersionCreate> versions,
    required DateTime takenAt,
    required MediaType mediaType,
    required String eventPublicId,
  }) async {
    final result = await _mediaRepository.shareMedia(
        takenAt: takenAt,
        versions: versions,
        mediaType: mediaType,
        eventId: eventId,
        eventPublicId: eventPublicId,
        inMessage: false);

    await result.whenError((error) async {
      addError(error);
      emit(MediaUploadFailed());
    });

    return result.tryGetSuccess()?.id;
  }

  Future<String> _getFileName(
      String eventTitle, DateTime takenAt, String extension) async {
    final pinfo = await PackageInfo.fromPlatform();
    final strippedTitle = eventTitle.replaceAll(' ', '_').replaceAll("'", "");
    String maybeAdd0(int i) => i < 10 ? '0$i' : i.toString();
    final dateString =
        '${takenAt.year}${maybeAdd0(takenAt.month)}${maybeAdd0(takenAt.day)}';
    final now = DateTime.now();
    final timestampString = '${now.millisecond}${now.microsecond}';
    return '${pinfo.appName}_${strippedTitle}_${dateString}_$timestampString.$extension';
  }

  @override
  Future<void> close() async {
    _uploadSubscription.cancel();
    super.close();
  }

  final int eventId;
  final MediaRepository _mediaRepository;
  late final StreamSubscription _uploadSubscription;
}
