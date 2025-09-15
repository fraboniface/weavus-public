import 'dart:convert';
import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

import 'package:app/auth/auth.dart';
import 'package:app/backend.dart';

class MockClient extends Mock implements http.Client {}

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const username = 'testuser';
  const oldAccess = 'oldaccess';
  const oldRefresh = 'oldrefresh';
  const newAccess = 'newaccess';
  const newRefresh = 'newrefresh';

  setUpAll(() {
    registerFallbackValue(http.Request('get', uri.resolve('some-endpoint')));
  });

  group('refreshToken', () {
    test('throws an exception if no refresh token is stored', () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'refreshToken'))
          .thenAnswer((_) async => null);

      expect(
          TokensManager().refreshToken(
            username: username,
            storage: storage,
            client: client,
          ),
          throwsA(isA<NoTokenStoredException>()));
    });
    test(
        'throws Exception and sets back future to null if response.status_code == 401',
        () async {
      final client = MockClient();
      final storage = MockSecureStorage();
      final tm = TokensManager();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => oldAccess);

      when(() => storage.read(key: 'refreshToken'))
          .thenAnswer((_) async => oldRefresh);

      const args = {'username': username, 'refresh_token': oldRefresh};
      when(() => client.post(uri.resolve('refresh'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(args)))
          .thenAnswer((_) async => http.Response('notimportant', 401));

      final future =
          tm.refreshToken(username: username, storage: storage, client: client);
      await expectLater(future, throwsA(isA<UnauthorizedException>()));

      verifyNever(() =>
          storage.write(key: any(named: 'key'), value: any(named: 'value')));
      expect(tm.futureIsNull, equals(true));
    });
    test(
        'returns old access token if data does not have access_token and refresh_token keys',
        () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => oldAccess);

      when(() => storage.read(key: 'refreshToken'))
          .thenAnswer((_) async => oldRefresh);

      const args = {'username': username, 'refresh_token': oldRefresh};
      final responseBody =
          jsonEncode({'access_token': newAccess, 'refresh_tokzut': newRefresh});
      when(() => client.post(uri.resolve('refresh'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(args)))
          .thenAnswer((_) async => http.Response(responseBody, 200));

      final newToken = await TokensManager().refreshToken(
        username: username,
        storage: storage,
        client: client,
      );

      expect(newToken, equals(oldAccess));
      verifyNever(() =>
          storage.write(key: any(named: 'key'), value: any(named: 'value')));
    });
    test('works as expected when all is good', () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => newAccess);

      when(() => storage.read(key: 'refreshToken'))
          .thenAnswer((_) async => oldRefresh);

      // this is for MockSecureStorage.write to return Future<void> instead of null
      when(() =>
              storage.write(key: any(named: 'key'), value: any(named: 'value')))
          .thenAnswer((_) async {});

      const args = {'username': username, 'refresh_token': oldRefresh};
      final responseBody =
          jsonEncode({'access_token': newAccess, 'refresh_token': newRefresh});

      when(() => client.post(uri.resolve('refresh'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(args)))
          .thenAnswer((_) async => http.Response(responseBody, 200));

      final newToken = await TokensManager()
          .refreshToken(username: username, storage: storage, client: client);

      expect(newToken, equals(newAccess));
      verify(() => storage.read(key: 'refreshToken')).called(1);
      verify(() => client.post(uri.resolve('refresh'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(args))).called(1);
      verify(() => storage.write(key: 'refreshToken', value: newRefresh))
          .called(1);
      verify(() => storage.write(key: 'accessToken', value: newAccess))
          .called(1);
      verify(() => storage.read(key: 'accessToken')).called(1);
    });

    test(
        "prevent simultaneous backend requests and instead have simultaneous calls wait for the same future",
        () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => newAccess);
      when(() => storage.read(key: 'refreshToken'))
          .thenAnswer((_) async => oldRefresh);

      // this is for MockSecureStorage.write to return Future<void> instead of null
      when(() =>
              storage.write(key: any(named: 'key'), value: any(named: 'value')))
          .thenAnswer((_) async {});

      const args = {'username': username, 'refresh_token': oldRefresh};
      final responseBody =
          jsonEncode({'access_token': newAccess, 'refresh_token': newRefresh});

      when(() => client.post(uri.resolve('refresh'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(args)))
          .thenAnswer((_) async => http.Response(responseBody, 200));

      final tokensManager = TokensManager();
      // call refreshToken function twice at the same time
      String? token1;
      final future1 = tokensManager
          .refreshToken(username: username, storage: storage, client: client)
          .then((t) => token1 = t);
      String? token2;
      final future2 = tokensManager
          .refreshToken(username: username, storage: storage, client: client)
          .then((t) => token2 = t);

      await Future.wait([future1, future2]);

      expect(token1, equals(newAccess));
      expect(token2, equals(token1));
      verify(() => storage.read(key: 'refreshToken')).called(1);
      verify(() => client.post(uri.resolve('refresh'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(args))).called(1);
      verify(() => storage.write(key: 'refreshToken', value: newRefresh))
          .called(1);
      verify(() => storage.write(key: 'accessToken', value: newAccess))
          .called(1);
      verify(() => storage.read(key: 'accessToken')).called(2);
    });
  });

  group('requestWrapper', () {
    test('returns Error if no access token is stored', () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => null);

      final request = http.Request('get', uri.resolve('some-endpoint'));
      final result =
          await requestWrapper(request, storage: storage, client: client);

      expect(result, isA<Error>());
      expect(result.tryGetError(), isA<NoTokenStoredException>());
    });
    test('returns SocketException as is', () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => oldAccess);

      final request = http.Request('get', uri.resolve('some-endpoint'));
      const socketException = SocketException('Not internet');
      when(() => client.send(request)).thenThrow(socketException);
      final result =
          await requestWrapper(request, storage: storage, client: client);

      expect(result, isA<Error>());
      expect(result.tryGetError(), equals(socketException));
    });
    test('returns response if statusCode == successCode', () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => oldAccess);

      final request = http.Request('get', uri.resolve('some-endpoint'));
      final stream = Stream.fromIterable([
        [1, 2],
        [3, 4]
      ]);
      const successCode = 1234;
      final streamedResponse = http.StreamedResponse(stream, successCode);
      final response = await http.Response.fromStream(streamedResponse);
      when(() => client.send(request))
          .thenAnswer((_) async => streamedResponse);

      final result = await requestWrapper(
        request,
        successCode: successCode,
        storage: storage,
        client: client,
      );

      expect(result, isA<Success>());
      final res = result.tryGetSuccess()!;
      expect(res.bodyBytes, equals(response.bodyBytes));
      expect(res.statusCode, equals(response.statusCode));
      verify(() => storage.read(key: 'accessToken')).called(1);
      verify(() => client.send(request)).called(1);
      verifyNever(() => storage.read(key: 'refreshToken'));
    });
    test(
        'if first request fails with code != 401 returns Exception with reasonPhrase',
        () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => oldAccess);

      final request = http.Request('get', uri.resolve('some-endpoint'));
      final stream = Stream.fromIterable([
        [1, 2],
        [3, 4]
      ]);
      const reason = "I unfortunately don't like you";
      final streamedResponse =
          http.StreamedResponse(stream, 403, reasonPhrase: reason);
      when(() => client.send(request))
          .thenAnswer((_) async => streamedResponse);

      final result =
          await requestWrapper(request, storage: storage, client: client);

      expect(result, isA<Error>());
      final error = result.tryGetError();
      expect(error, isException);
      expect(error.toString(), equals(const HttpException(reason).toString()));
      verify(() => storage.read(key: 'accessToken')).called(1);
      verify(() => client.send(request)).called(1);
      verifyNever(() => storage.read(key: 'refreshToken'));
    });
    test(
        'if first request fails with code 401, calls refresh, retries and returns Exception with reasonPhrase if fails again',
        () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => oldAccess);
      when(() => storage.read(key: 'refreshToken'))
          .thenAnswer((_) async => oldRefresh);
      // this is for MockSecureStorage.write to return Future<void> instead of null
      when(() =>
              storage.write(key: any(named: 'key'), value: any(named: 'value')))
          .thenAnswer((_) async {});

      final stream = Stream.fromIterable([
        [1, 2],
        [3, 4]
      ]);
      const reason = "I unfortunately don't like you";
      final streamedResponse =
          http.StreamedResponse(stream, 401, reasonPhrase: reason);
      when(() => client.send(any())).thenAnswer((_) async => streamedResponse);

      const args = {'username': username, 'refresh_token': oldRefresh};
      final responseBody =
          jsonEncode({'access_token': newAccess, 'refresh_token': newRefresh});
      when(() => client.post(uri.resolve('refresh'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(args)))
          .thenAnswer((_) async => http.Response(responseBody, 200));

      final request = http.Request('get', uri.resolve('some-endpoint'));
      final result = await requestWrapper(request,
          storage: storage,
          client: client,
          jwtDecode: (String _) => JWT({'sub': username}));

      expect(result, isA<Error>());
      final error = result.tryGetError();
      expect(error, isException);
      expect(error.toString(), equals(const HttpException(reason).toString()));
      verify(() => storage.read(key: 'accessToken')).called(2);
      verify(() => client.send(any())).called(2);
      verify(() => storage.read(key: 'refreshToken')).called(1);
    });
    test(
        'if first request fails, calls refresh, retries and returns response if success',
        () async {
      final client = MockClient();
      final storage = MockSecureStorage();

      // allows to return oldAccess on the first call and newAccess on the second
      final List<String?> answers = [oldAccess, newAccess];
      when(() => storage.read(key: 'accessToken'))
          .thenAnswer((_) async => answers.removeAt(0));

      when(() => storage.read(key: 'refreshToken'))
          .thenAnswer((_) async => oldRefresh);
      // this is for MockSecureStorage.write to return Future<void> instead of null
      when(() =>
              storage.write(key: any(named: 'key'), value: any(named: 'value')))
          .thenAnswer((_) async {});

      final stream = Stream.fromIterable([
        [1, 2],
        [3, 4]
      ]);
      final goodStreamedResponse = http.StreamedResponse(stream, 200);
      final response = await http.Response.fromStream(goodStreamedResponse);
      when(() => client.send(any())).thenAnswer((invocation) async {
        final request = invocation.positionalArguments[0] as http.Request;
        final token = request.headers['Authorization']!.split(' ').last;
        if (token == oldAccess) {
          return http.StreamedResponse(stream, 401);
        } else if (token == newAccess) {
          return goodStreamedResponse;
        } else {
          return http.StreamedResponse(stream, 500);
        }
      });

      const args = {'username': username, 'refresh_token': oldRefresh};
      final responseBody =
          jsonEncode({'access_token': newAccess, 'refresh_token': newRefresh});
      when(() => client.post(uri.resolve('refresh'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(args)))
          .thenAnswer((_) async => http.Response(responseBody, 200));

      final request = http.Request('get', uri.resolve('some-endpoint'));
      final result = await requestWrapper(request,
          storage: storage,
          client: client,
          jwtDecode: (String _) => JWT({'sub': username}));

      expect(result, isA<Success>());
      final res = result.tryGetSuccess()!;
      expect(res.bodyBytes, equals(response.bodyBytes));
      expect(res.statusCode, equals(response.statusCode));
      verify(() => storage.read(key: 'accessToken')).called(2);
      verify(() => client.send(any())).called(2);
      verify(() => storage.read(key: 'refreshToken')).called(1);
      verify(() => storage.write(key: 'refreshToken', value: newRefresh))
          .called(1);
      verify(() => storage.write(key: 'accessToken', value: newAccess))
          .called(1);
    });
  });
}
