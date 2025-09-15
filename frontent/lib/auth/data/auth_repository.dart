import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:app/backend.dart';
import 'package:app/users/users.dart';
import 'package:app/notifications/notifications.dart';

/// Repository holding the API calls related to user login and registration.
class AuthRepository {
  Stream<User> get userStream => _userController.stream;

  /// Creates a new user in DB with the corresponding parameters.
  /// If successful, saves the returned access and refresh token to secure storage.
  Future<Result<bool, Exception>> register(
      {required String firstname,
      required String lastname,
      required String username,
      required String language}) async {
    String? fcmToken = await NotificationsService.getFirebaseMessagingToken();
    final user = {
      'firstname': firstname,
      'lastname': lastname,
      'username': username,
      'language': language,
      'app_registration_token': fcmToken
    };
    // TODO: switch back to /register when backend is ready
    var request = http.Request("POST", uri.resolve('register/new'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(user);
    final result =
        await requestWrapper(request, successCode: 201, includeToken: false);

    return result.when((response) {
      final data = safeDecode(response.bodyBytes);
      final tokens = <String, String>{
        'access_token': data['access_token'],
        'refresh_token': data['refresh_token'],
      };
      tokensManager.saveTokens(tokens);
      _userController.sink.add(User.fromJson(data['user']));
      return const Success(true);
    }, (error) => Error(error));
  }

  /// Logs the user in using his or her username and one-time-passcode.
  /// Also sends the current FCM app registration token to update it
  /// on the backend side.
  Future<Result<bool, Exception>> login(
      {required String username, required String otp}) async {
    String? fcmToken = await NotificationsService.getFirebaseMessagingToken();
    var args = {
      'username': username,
      'otp': otp,
      'app_registration_token': fcmToken
    };
    // TODO: switch back to /login when backend is ready
    var request = http.Request("POST", uri.resolve('login/new'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(args);
    final result = await requestWrapper(request, includeToken: false);

    return result.when((response) async {
      final data = safeDecode(response.bodyBytes);
      final bool userExists = data['user_exists'];
      if (userExists) {
        final tokens = <String, String>{
          'access_token': data['access_token'],
          'refresh_token': data['refresh_token'],
        };
        tokensManager.saveTokens(tokens);
        _userController.sink.add(User.fromJson(data['user']));
        return const Success(true);
      } else {
        return const Success(false);
      }
    }, (error) => Error(error));
  }

  Future<bool> backendLogout() async {
    var request = http.Request("GET", uri.resolve('logout'));
    final result =
        await requestWrapper(request, includeToken: true, successCode: 204);
    return result.isSuccess();
  }

  Future<Result<bool, Exception>> sendOTP({required String username}) async {
    var args = {'username': username};
    var request = http.Request("POST", uri.resolve('phone-send-otp'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(args);
    final result = await requestWrapper(request, includeToken: false);
    return result.when(
        (success) => const Success(true), (error) => Error(error));
  }

  /// Updates the FCM token stored in the backend as app registration token.
  /// Stores the same value in secure storage. Thus, the value stored in
  /// secture storage is supposedly always the same as that stored in the backend DB.
  Future<Result<bool, Exception>> updateFCMToken([String? newToken]) async {
    newToken ??= await NotificationsService.getFirebaseMessagingToken();
    var request = http.Request("PATCH", uri.resolve('fcm-token'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode({'token': newToken});
    final result = await requestWrapper(request);
    return result.when((success) {
      return const Success(true);
    }, (error) => Error(error));
  }

  final StreamController<User> _userController = StreamController<User>();
}
