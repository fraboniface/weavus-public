import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:multiple_result/multiple_result.dart';

import 'package:app/auth/auth.dart';

export 'package:multiple_result/multiple_result.dart';

/// Exception thrown when the call to refresh fails with status code 401,
/// meaning the refresh token has been revoked or the user has logged
/// in on another device.
class UnauthorizedException implements Exception {}

class NoTokenStoredException implements Exception {}

const deepLinksHost = 'weavus.app';
//const String backendUri = 'http://192.168.1.46:5000';
//const String backendUri = 'https://weavus-test-api.onrender.com';
const String backendUri = 'https://api.weavus.app';
final uri = Uri.parse(backendUri);

final httpClient = http.Client();
final tokensManager = TokensManager();

dynamic safeDecode(Uint8List bytes) {
  return jsonDecode(utf8.decode(bytes));
}

http.Request copyRequest(http.Request request) =>
    http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..bodyBytes = request.bodyBytes
      ..encoding = request.encoding
      ..persistentConnection = request.persistentConnection
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects;

/// Wraps an http request with token-based security and error handling.
///
/// If [includeToken] is true (default), looks for an access token in secure
/// storage and adds it as the Authorization header of the request.
/// Returns an error if no access token is found in secure storage.
///
/// If the request is successfull, which is determined by comparing
/// [successCode] with the status code of the response, returns the response.
///
/// If the request fails with a 401 UNAUTHORIZED status code, it could be
/// because the access token has expired and should be refreshed.
/// Thus, [refreshToken] is called. If that refresh is successful and returns
/// a new access token, the request is retried using that new token.
/// If it succeeds, returns the response.
///
/// If the response's status code is not 401 or any of those steps fails,
/// returns an error with the reason phrase of the response as error message.
///
/// Other parameters are for testing / mocking purposes.
Future<Result<http.Response, Exception>> requestWrapper(http.Request request,
    {int successCode = 200,
    includeToken = true,
    http.Client? client,
    Duration? timeout,
    FlutterSecureStorage? storage,
    Function(String)? jwtDecode}) async {
  String? token;
  if (includeToken) {
    storage ??= const FlutterSecureStorage();
    token = await storage.read(key: 'accessToken');
    if (token != null) {
      request.headers['Authorization'] = "Bearer $token";
    } else {
      return Error(NoTokenStoredException());
    }
  }
  try {
    client ??= httpClient;
    late final http.StreamedResponse streamedResponse;
    if (timeout != null) {
      streamedResponse = await client.send(request).timeout(timeout);
    } else {
      streamedResponse = await client.send(request);
    }
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == successCode) {
      return Success(response);
    } else {
      if (token != null && response.statusCode == 401) {
        jwtDecode ??= JWT.decode;
        final decodedToken = jwtDecode(token);
        final username = decodedToken.payload['sub'];
        final newAccessToken = await tokensManager.refreshToken(
            username: username, client: client, storage: storage);
        if (newAccessToken != null) {
          final newRequest = copyRequest(request);
          newRequest.headers['Authorization'] = "Bearer $newAccessToken";
          final streamedResponse = await client.send(newRequest);
          final response = await http.Response.fromStream(streamedResponse);
          if (response.statusCode == successCode) {
            return Success(response);
          }
        }
      }
      String reason = response.reasonPhrase ?? "";
      try {
        reason += ": ${safeDecode(response.bodyBytes)['detail']}";
      } catch (e) {
        // Do nothing (but can't be empty to avoid linter warning)
      }
      return Error(HttpException(reason));
    }
  } on SocketException catch (e) {
    return Error(e);
  } on UnauthorizedException catch (e) {
    return Error(e);
  } on TimeoutException catch (e) {
    return Error(e);
  } on http.ClientException catch (e) {
    return Error(e);
  }
}
