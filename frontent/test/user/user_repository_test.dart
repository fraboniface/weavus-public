import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:multiple_result/multiple_result.dart';
import 'package:app/users/users.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final repository = UserRepository();
  const username = '1234';
  const firstname = 'Jean';
  const lastname = 'Bon';

  group('editUser', () {
    test('transmits error on error', () async {
      final error = Exception("Test error");
      Future<Result<http.Response, Exception>> wrapper(http.Request request,
              {int successCode = 200}) async =>
          Error(error);
      final result = await repository.editUser(
          firstname: firstname,
          lastname: lastname,
          username: username,
          wrapRequest: wrapper);

      expect(result, isA<Error>());
      expect(result.tryGetError(), error);
    });
    test('returns error if data is malformed', () async {
      final response = http.Response('malformed', 200);
      Future<Result<http.Response, Exception>> wrapper(http.Request request,
              {int successCode = 200}) async =>
          Success(response);
      final result = await repository.editUser(
          firstname: firstname,
          lastname: lastname,
          username: username,
          wrapRequest: wrapper);

      expect(result, isA<Error>());
      expect(result.tryGetError(), isException);
    });
    test('returns User if all is well', () async {
      final user = User(
          id: 1,
          username: username,
          firstname: firstname,
          lastname: lastname,
          createdAt: DateTime.now());
      final json = jsonEncode(user);
      final response = http.Response(json, 200);
      Future<Result<http.Response, Exception>> wrapper(http.Request request,
              {int successCode = 200}) async =>
          Success(response);
      final result = await repository.editUser(
          firstname: firstname,
          lastname: lastname,
          username: username,
          wrapRequest: wrapper);

      expect(result, isA<Success>());
      expect(result.tryGetSuccess(), user);
    });
  });
}
