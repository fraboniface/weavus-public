import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'package:app/backend.dart';

class TokensManager {
  Future<void>?
      _refreshTokenFuture; // This will hold the future of the ongoing refresh token operation, if any.

  bool get futureIsNull => _refreshTokenFuture == null;

  /// Refreshes the access token and returns the new one, or the old one if unsuccessful.
  ///
  /// We want to avoid simultaneous refreshes as the first one may cause the second to return a 401 error
  /// and log out the user. [_refreshTokenFuture] acts as a lock/semaphore so that, if this function is called twice in a row,
  /// the second call will just wait for the tokens to be refreshed by the first call instead of calling the backend.
  Future<String?> refreshToken({
    required String username,
    FlutterSecureStorage? storage,
    http.Client? client,
  }) async {
    if (_refreshTokenFuture == null) {
      // No ongoing refresh, start refreshing
      _refreshTokenFuture = _refreshAccessToken(
          username: username, storage: storage, client: client);
      try {
        // Wait for refresh to complete
        await _refreshTokenFuture;
      } finally {
        // set back to null even in case of error
        _refreshTokenFuture = null;
      }
    } else {
      await _refreshTokenFuture; // Wait for the ongoing refresh to complete
    }
    storage ??= const FlutterSecureStorage();
    final accessToken = await storage.read(key: 'accessToken');
    if (accessToken == null) {
      throw NoTokenStoredException();
    }
    return accessToken;
  }

  /// Attempts to obtain a new access token using the refresh token
  /// stored in secure storage.
  ///
  /// If successfull, stores the new tokens in secure storage.
  /// If the response is a 401 error, throws a [UnauthorizedException] that will log the user out.
  Future<void> _refreshAccessToken({
    required String username,
    FlutterSecureStorage? storage,
    http.Client? client,
  }) async {
    storage ??= const FlutterSecureStorage();
    String? refreshToken = await storage.read(key: 'refreshToken');
    if (refreshToken == null) {
      throw NoTokenStoredException();
    }
    client ??= httpClient;
    final args = {'username': username, 'refresh_token': refreshToken};
    final response = await client.post(uri.resolve('refresh'),
        headers: {'Content-Type': 'application/json'}, body: jsonEncode(args));

    if (response.statusCode == 200) {
      final data = safeDecode(response.bodyBytes);
      if (data.containsKey('access_token') &&
          data.containsKey('refresh_token')) {
        final tokens = Map<String, String>.from(data);
        await saveTokens(tokens, storage);
      }
    } else if (response.statusCode == 401) {
      throw UnauthorizedException();
    }
  }

  Future<void> saveTokens(Map<String, String> tokens,
      [FlutterSecureStorage? storage]) async {
    storage ??= const FlutterSecureStorage();
    await storage.write(key: 'accessToken', value: tokens['access_token']);
    await storage.write(key: 'refreshToken', value: tokens['refresh_token']);
  }

  Future<void> eraseTokens([FlutterSecureStorage? storage]) async {
    storage ??= const FlutterSecureStorage();
    await storage.delete(key: 'accessToken');
    await storage.delete(key: 'refreshToken');
  }
}
