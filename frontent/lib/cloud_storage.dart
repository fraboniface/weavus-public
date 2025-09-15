import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import 'package:app/backend.dart';
import 'package:app/media/media.dart';

Future<Result<String, Exception>> uploadFile(
    {required String objectName,
    XFile? file,
    Uint8List? bytes,
    MediaType? mediaType,
    Dio? passedDio,
    StreamController<MapEntry<MediaVersionType, double>>? progressController,
    MediaVersionType versionType = MediaVersionType.original}) async {
  final dio = passedDio ?? Dio();
  if (file == null) {
    if (bytes == null || mediaType == null) {
      throw Exception(
          "If file is null, then mediaType and bytes must be provided.");
    }
  }
  if (mediaType == null) {
    try {
      mediaType = getFileType(file!);
    } on Exception catch (e) {
      return Error(e);
    }
  }
  final s3AccessResult = await getStorageAccess(objectName);
  Map<String, dynamic>? signedUrlData;
  s3AccessResult.whenSuccess((data) => signedUrlData = data);
  if (s3AccessResult.isError() || signedUrlData == null) {
    final error = s3AccessResult.tryGetError() ?? NoStorageAccessException();
    return Error(error);
  }

  // I had to use dio for file upload as http wouldn't work
  bytes ??= await file!.readAsBytes();
  final fileToUpload = MultipartFile.fromBytes(bytes,
      filename: objectName, contentType: mediaType);

  var formData = FormData.fromMap({'file': fileToUpload})
    ..fields.addAll(List<MapEntry<String, String>>.from(
        Map<String, String>.from(signedUrlData!['fields']).entries));

  // sends upload progress through stream to GalleryCubit
  // the progress value isn't actually used
  final response = await dio.post(signedUrlData!['url']!,
      data: formData,
      onSendProgress: progressController != null
          ? (count, total) =>
              progressController.sink.add(MapEntry(versionType, count / total))
          : null);
  if (passedDio == null) {
    dio.close();
  }

  if (response.statusCode == 204) {
    final baseUrl = Uri.parse(signedUrlData!['url']);
    final bucketName = baseUrl.path.substring(1); // removes initial "/"
    final objectUri = Uri(
        scheme: baseUrl.scheme,
        host: "$bucketName.${baseUrl.host}",
        path: "/$objectName");
    final objectUrl = objectUri.toString();
    return Success(objectUrl);
  } else {
    String reason = response.statusMessage ?? "";
    try {
      reason += ": ${response.data['detail']}";
    } catch (e) {
      // do nothing
    }
    return Error(Exception(reason));
  }
}

Future<Result<Map<String, dynamic>, Exception>> getStorageAccess(
    String objectName) async {
  var request = http.Request("POST", uri.resolve('get-storage-access'));
  request.headers['Content-Type'] = "application/json";
  request.body = jsonEncode({'object_name': objectName});
  final result = await requestWrapper(request);
  return result.when((response) {
    final signedUrlData = safeDecode(response.bodyBytes);
    return Success(signedUrlData);
  }, (error) => Error(error));
}
