import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;

import 'package:app/backend.dart';
import 'user_models.dart';

/// Class in charge of API calls related to user edition.
/// Calls to endpoint related to login or registration are handled by [AuthRepository].
class UserRepository {
  /// Saves modifications to the user's first name, last name or username.
  ///
  /// As of the writing of this doc, there is no proper process for the user
  /// to changer his or her phone number (username), so this function is
  /// only used for the first name and last name.
  Future<Result<User, Exception>> editUser(
      {required String firstname,
      required String lastname,
      required String username,
      Future<Result<http.Response, Exception>> Function(http.Request,
              {int successCode})?
          wrapRequest}) async {
    wrapRequest ??= requestWrapper;
    final user = {
      'firstname': firstname,
      'lastname': lastname,
      'username': username,
    };
    var request = http.Request("PUT", uri.resolve('user'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(user);
    final result = await wrapRequest(request);

    return result.when((response) {
      try {
        final userData = safeDecode(response.bodyBytes);
        log('User with id ${userData['id']} has been updated');
        return Success(User.fromJson(userData));
      } catch (e) {
        return Error(Exception(e));
      }
    }, (error) => Error(error));
  }

  /// Replaces the user's profile picture with a new one stored at [imageUrl].
  Future<Result<String, Exception>> changeProfilePicture(
      {required String imageUrl}) async {
    final data = {'image_url': imageUrl};
    var request = http.Request("PATCH", uri.resolve('profile-picture'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final result = await requestWrapper(request);
    return result.when((success) => Success(imageUrl), (error) => Error(error));
  }

  Future<Result<bool, Exception>> deleteProfilePicture() async {
    var request = http.Request("DELETE", uri.resolve('profile-picture'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when(
        (success) => const Success(true), (error) => Error(error));
  }

  Future<Result<bool, Exception>> setPreferredCurrency(String currency) async {
    var request = http.Request("PATCH", uri.resolve('user/currency/$currency'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when(
        (success) => const Success(true), (error) => Error(error));
  }

  Future<Result<bool, Exception>> deleteAccount(
      {required bool deleteData}) async {
    final queryParams = {'data': deleteData.toString()};
    var request = http.Request(
        "DELETE", uri.resolve('user').replace(queryParameters: queryParams));
    final result = await requestWrapper(request);
    return result.when(
        (success) => const Success(true), (error) => Error(error));
  }
}
