import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';

import 'package:app/media/media.dart';

class InvalidFileTypeException implements Exception {}

class VideoTooLongException implements Exception {}

const int maxThumbnailDim = 720;
const int maxLightWeightImage = 1000000;
const int maxLightDimVideo = 720;
const String videoBitrate = '1200k';
const String audioBitrate = '128k';
const Duration maxVideoDuration = Duration(minutes: 10);
const allowedTypes = ['image', 'video', 'audio'];

Future<
    ({
      DateTime takenAt,
      MediaType mediaType,
      List<MediaVersionCreate> versions
    })> fileToMediaVersions(XFile file) async {
  final mediaType = getFileType(file);
  DateTime? takenAt;
  MediaType newMediaType = mediaType;
  List<MediaVersionCreate> versions = [];
  if (mediaType.type == 'image') {
    if (mediaType.subtype == 'gif') {
      takenAt = DateTime.now();
    } else {
      takenAt = await getImageDateFromExif(file: file);
    }
    if (mediaType.subtype == 'heic') {
      file = await convertToJPEG(file);
      newMediaType = MediaType('image', 'jpeg');
    }
    versions = await fileToImageVersions(file);
  } else if (mediaType.type == 'video') {
    takenAt = (await getVideoInformation(file.path)).takenAt;
    versions = await fileToVideoVersions(file);
    newMediaType = MediaType('video', 'mp4');
  }
  takenAt ??= await file.lastModified();
  return (takenAt: takenAt, mediaType: newMediaType, versions: versions);
}

Future<Map> saveToGallery(String path, String fileName) async {
  final file = XFile(path);
  final format = getFileType(file);
  late final Map res;
  switch (format.subtype) {
    case 'jpeg':
      {
        // remove EXIF data for the image to appear on top of the gallery
        // (and also for privacy of other users)
        final originalBytes = await file.readAsBytes();
        final noExifBytes = await removeExif(originalBytes);
        res = await ImageGallerySaver.saveImage(noExifBytes, name: fileName);
        break;
      }
    case 'mp4':
      final newPath = '${path.substring(0, path.length - 4)}_modified.mp4';
      await removeVideoMetadata(path, newPath);
      res = await ImageGallerySaver.saveFile(newPath, name: fileName);
    default:
      res = await ImageGallerySaver.saveFile(path, name: fileName);
  }
  return res;
}

/// Retrieves the MIME type of [file].
///
/// First attempts to retrieve it directly.
/// If that fails, guesses from the file extension.
MediaType getFileType(XFile file) {
  late MediaType mediaType;
  if (file.mimeType != null) {
    final types = file.mimeType!.split('/');
    mediaType = MediaType(types[0], types[1]);
    if (!allowedTypes.contains(mediaType.type)) {
      throw InvalidFileTypeException();
    }
    return mediaType;
  } else {
    String extension = file.name.split('.').last.toLowerCase();
    switch (extension) {
      case 'jpg' || 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'heic' || 'heif':
        return MediaType('image', 'heic');
      case 'gif':
        return MediaType('image', 'gif');
      case 'mp4':
        return MediaType('video', 'mp4');
      case 'mov':
        return MediaType('video', 'quicktime');
      default:
        throw InvalidFileTypeException();
    }
  }
}
