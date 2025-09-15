import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:exif/exif.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import 'package:app/media/media.dart';

Future<XFile?> pickImage(
    {double? maxDim, bool fromCamera = false, bool frontCamera = false}) async {
  final image = await ImagePicker().pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice:
          frontCamera ? CameraDevice.front : CameraDevice.rear,
      maxHeight: maxDim,
      maxWidth: maxDim,
      requestFullMetadata: false);
  return image;
}

Future<XFile?> compressImage(String path, {int compressQuality = 95}) async {
  final splitPath = path.split('.');
  final main = splitPath.sublist(0, splitPath.length - 1).join('.');
  final extension = splitPath.last;
  final target = "${main}_compressed.$extension";
  return FlutterImageCompress.compressAndGetFile(path, target,
      quality: compressQuality);
}

Future<List<MediaVersionCreate>> fileToImageVersions(XFile file,
    {bool includeHD = false, int compressQuality = 50}) async {
  final MediaType format = getFileType(file);
  final Uint8List originalBytes = await file.readAsBytes();
  final img.Image image = await decodeImage(originalBytes, format);
  final original = MediaVersionCreate(
      version: MediaVersionType.original,
      bytes: originalBytes,
      width: image.width,
      height: image.height);
  if (original.width! < maxThumbnailDim && original.height! < maxThumbnailDim) {
    // image was small already
    return [original];
  }

  final thumbnailImage = await resizeImage(image, maxThumbnailDim);
  var bytes = await encodeImage(thumbnailImage, format, quality: 80);
  final thumbnail = MediaVersionCreate(
      version: MediaVersionType.thumbnail,
      bytes: bytes,
      width: thumbnailImage.width,
      height: thumbnailImage.height);

  if (originalBytes.length < maxLightWeightImage) {
    return [original, thumbnail];
  }

  bytes = await FlutterImageCompress.compressWithList(originalBytes,
      quality: compressQuality);
  final light = MediaVersionCreate(
      version: MediaVersionType.light,
      bytes: bytes,
      width: image.width,
      height: image.height);

  if (includeHD) {
    return [original, light, thumbnail];
  } else {
    return [light, thumbnail];
  }
}

Future<img.Image> decodeImage(Uint8List bytes, MediaType format) async {
  if (format.type != 'image') {
    throw Exception("Input is not an image");
  }
  img.Image? image;
  switch (format.subtype) {
    case 'png':
      image = img.decodePng(bytes);
      break;
    case 'jpeg':
      image = img.decodeJpg(bytes);
      break;
    case 'gif':
      image = img.decodeGif(bytes);
    case 'heic':
      throw Exception("HEIC images not supported");
    default:
      image = img.decodeImage(bytes);
  }
  if (image == null) {
    throw InvalidFileTypeException();
  }
  return image;
}

Future<Uint8List> encodeImage(img.Image image, MediaType format,
    {int quality = 100}) async {
  switch (format.subtype) {
    case 'png':
      return img.encodePng(image);
    case 'jpeg':
      return img.encodeJpg(image, quality: quality);
    case 'gif':
      return img.encodeGif(image);
    case 'heic':
      throw InvalidFileTypeException();
    default:
      throw InvalidFileTypeException();
  }
}

Future<img.Image> resizeImage(img.Image original, int newSize) async {
  img.Image image;
  if (original.height > original.width) {
    image = img.copyResize(original, height: newSize);
  } else {
    image = img.copyResize(original, width: newSize);
  }
  return image;
}

Future<XFile> convertToJPEG(XFile file) async {
  final tmpDir = (await getTemporaryDirectory()).path;
  final target = '$tmpDir/${DateTime.now().millisecondsSinceEpoch}.jpg';
  final result = await FlutterImageCompress.compressAndGetFile(
    file.path,
    target,
    format: CompressFormat.jpeg,
    quality: 100,
  );
  if (result != null) {
    return result;
  } else {
    throw Exception(
        UnsupportedError('HEIC image could not be converted to JPEG'));
  }
}

Future<DateTime?> getImageDateFromExif({XFile? file, Uint8List? bytes}) async {
  final Map<String, IfdTag>? data;
  if (bytes != null) {
    data = await readExifFromBytes(bytes);
  } else if (file != null) {
    data = await readExifFromFile(File(file.path));
  } else {
    return null;
  }
  DateTime? dt;
  final dateTimeOriginal = data['EXIF DateTimeOriginal'];
  if (dateTimeOriginal != null) {
    dt = DateFormat('yyyy:MM:dd HH:mm:ss').parse(dateTimeOriginal.toString());
  } else {
    // try other tag in case EXIF DateTimeOriginal is not present
    final imageDateTime = data['Image DateTime'];
    if (imageDateTime != null) {
      dt = DateFormat('yyyy:MM:dd HH:mm:ss').parse(imageDateTime.toString());
    }
  }
  return dt?.toUtc(); // EXIF timestamps are in local time
}

Future<Uint8List> removeExif(Uint8List sourceBytes) async {
  return FlutterImageCompress.compressWithList(sourceBytes, quality: 100);
}
