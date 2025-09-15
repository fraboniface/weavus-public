import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:ulid/ulid.dart';

import 'package:app/backend.dart';
import 'package:app/cloud_storage.dart';
import 'package:app/media/media.dart';

class NoStorageAccessException implements Exception {}

class MediaRepository {
  Stream<MapEntry<int, Media?>> get mediaStream => _mediaController.stream;
  Stream<MapEntry<MediaVersionType, double>> get progressStream =>
      _progressController.stream;

  final _mediaController = StreamController<MapEntry<int, Media?>>.broadcast();
  final _progressController =
      StreamController<MapEntry<MediaVersionType, double>>.broadcast();

  void addToStream(Media media) =>
      _mediaController.sink.add(MapEntry(media.id, media));

  void addDeletedMediaToStream(int mediaId) =>
      _mediaController.sink.add(MapEntry(mediaId, null));

  Future<Result<Media, Exception>> shareMedia(
      {required List<MediaVersionCreate> versions,
      required DateTime takenAt,
      required MediaType mediaType,
      required int eventId,
      required String eventPublicId,
      bool inMessage = false,
      double? latitude,
      double? longitude}) async {
    final mediaPublicId = Ulid();
    final objectNameRoot = 'events/$eventPublicId/$mediaPublicId';
    bool allUploadsPassed =
        await _tryUploadVersions(versions, objectNameRoot, mediaType, eventId);
    if (!allUploadsPassed) {
      return Error(Exception());
    }

    // all versions have been uploaded successfully => update the DB
    final data = {
      'event_id': eventId,
      'public_id': mediaPublicId.toUuid(),
      'media_type': mediaType.type,
      'taken_at': takenAt.toString(),
      'in_message': inMessage,
      'versions': versions
    };
    if (latitude != null && longitude != null) {
      data['latitude'] = latitude;
      data['longitude'] = longitude;
    }
    var request = http.Request("POST", uri.resolve('media'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);

    final result = await requestWrapper(request, successCode: 201);
    return result.when((response) {
      final mediaData = safeDecode(response.bodyBytes);
      final media = Media.fromJson(mediaData);
      addToStream(media);
      return Success(media);
    }, (error) => Error(error));
  }

  Future<Result<bool, Exception>> deleteMedia(int mediaId) async {
    final request = http.Request("DELETE", uri.resolve('media/$mediaId'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when((success) {
      addDeletedMediaToStream(mediaId);
      return const Success(true);
    }, (error) => Error(error));
  }

  Future<Result<Media, Exception>> getMedia(int mediaId) async {
    final request = http.Request("GET", uri.resolve('media/$mediaId'));
    final result = await requestWrapper(request);
    return result.when((response) {
      final mediaData = safeDecode(response.bodyBytes);
      return Success(Media.fromJson(mediaData));
    }, (error) => Error(error));
  }

  Future<Result<List<Media>, Exception>> getMultipleMedia(
      List<int> mediaIds) async {
    var request = http.Request("POST", uri.resolve('get-media-group'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode({'media_ids': mediaIds});
    final result = await requestWrapper(request);
    return result.when((response) {
      final mediaData = safeDecode(response.bodyBytes);
      final mediaList = <Media>[for (var m in mediaData) Media.fromJson(m)];
      return Success(mediaList);
    }, (error) => Error(error));
  }

  Future<void> triggerNotification(
      {required int eventId, required List<int> mediaIds}) async {
    final mediaGroup = {'event_id': eventId, 'media_ids': mediaIds};
    var request = http.Request("POST", uri.resolve('media-notify'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(mediaGroup);
    final result = await requestWrapper(request);
    return result.whenError((error) =>
        log("Error sending notificaiton after media upload", error: error));
  }

  void receiveMedia(List<dynamic> mediaIds) async {
    final result = await getMultipleMedia(List<int>.from(mediaIds));
    result.when((List<Media> mediaList) {
      for (var media in mediaList) {
        addToStream(media);
      }
    }, (error) => log("Media group could not be fetched"));
  }

  void dispose() {
    _mediaController.close();
  }

  Future<bool> _tryUploadVersions(List<MediaVersionCreate> versions,
      String objectNameRoot, MediaType mediaType, int eventId) async {
    final dio = Dio();
    bool allUploadsPassed = true;
    List<MediaVersionCreate> uploadedVersions = [];
    for (var v in versions) {
      if (!allUploadsPassed) break;
      if (mediaType.type == 'video' &&
          v.version == MediaVersionType.thumbnail) {
        mediaType = MediaType('image', 'jpg');
      }
      String extension = mediaType.subtype;
      String objectName = v.version == MediaVersionType.original
          ? '$objectNameRoot.$extension'
          : '${objectNameRoot}_${v.version.name}.$extension';
      final uploadResult = await uploadFile(
          objectName: objectName,
          bytes: v.bytes,
          mediaType: mediaType,
          passedDio: dio,
          progressController: _progressController,
          versionType: v.version);
      uploadResult.when((String objectUrl) {
        v.url = objectUrl;
        uploadedVersions.add(v);
      }, (error) => allUploadsPassed = false);
    }

    if (!allUploadsPassed) {
      // a version has failed to upload, delete versions that were already uploaded
      for (var v in uploadedVersions) {
        var request = http.Request("DELETE", uri.resolve('media-version'));
        request.headers['Content-Type'] = "application/json";
        request.body = jsonEncode({'url': v.url, 'event_id': eventId});
        await requestWrapper(request, successCode: 204);
        // if the above line fails, we can't do much more
      }
    }
    dio.close();
    return allUploadsPassed;
  }
}
