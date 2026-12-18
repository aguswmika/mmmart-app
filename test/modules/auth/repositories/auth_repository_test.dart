import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/auth/entities/auth_user.dart';
import 'package:mmmart_app/modules/auth/repositories/auth_repository.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/network/api_client.dart';
import 'package:mmmart_app/shared/network/api_config.dart';
import 'package:mmmart_app/shared/network/session_expired_notifier.dart';
import 'package:mmmart_app/shared/result.dart';
import 'package:mmmart_app/shared/storage/token_storage.dart';

typedef _Handler = Future<(int, Object?)> Function(RequestOptions options);

/// Hand-written HTTP adapter. Records every request and answers from [handler];
/// a handler that throws a [DioException] simulates a dropped connection.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final _Handler handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = await handler(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _envelope(Object? data) => {
  'data': data,
  'is_error': false,
  'http_status': 200,
};

Map<String, Object?> _refusal(int status, String message) => {
  'data': null,
  'is_error': true,
  'http_status': status,
  'message': message,
};

const _requestId = ' [Request-ID: 01a28773-762d-765f-a155-f4ef22cef3a9]';
const _access = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.test-payload';
const _refreshHex =
    '92631ad719872cb1278e486a02e5f8236ee2fde84188f8a820d074f0e9e7c9d2';

Map<String, Object?> _loginData() => {
  'access_token': _access,
  'refresh_token': _refreshHex,
  'expires_at': '2026-12-18T04:55:16.366132667Z',
  'token_type': 'Bearer',
  'user': {
    'id': '01a28773-6469-7c01-800d-0f1ed4c8f536',
    'name': 'Made Supervisor',
    'email': 'supervisor@kaossenja.test',
    'role': 'tenant_supervisor',
    'tenant_name': 'Kaos Senja',
  },
};

Map<String, Object?> _meData() => {
  'id': '01a28773-6469-7c01-800d-0f1ed4c8f536',
  'name': 'Made Supervisor',
  'email': 'supervisor@kaossenja.test',
  'role': 'tenant_supervisor',
  'tenant_id': '01a28773-231a-7c05-b747-4c6d1c9706ba',
  'tenant_name': 'Kaos Senja',
};

Failure _failureOf<T>(Result<T> result) => switch (result) {
  Err<T>(:final failure) => failure,
  Ok<T>() => fail('expected Err, got Ok'),
};

void main() {
  late InMemoryTokenStorage tokens;
  late SessionExpiredNotifier notifier;

  setUp(() {
    tokens = InMemoryTokenStorage();
    notifier = SessionExpiredNotifier();
  });

  tearDown(() async {
    await notifier.dispose();
  });

  /// Production wiring (ApiClient with its interceptor) over the fake adapter.
  AuthRepositoryImpl repoWith(_FakeAdapter adapter) {
    final client = ApiClient(
      config: ApiConfig('https://api.test'),
      tokens: tokens,
      sessionExpired: notifier,
      adapter: adapter,
    );
    return AuthRepositoryImpl(dio: client.dio, tokens: tokens);
  }

  group('login', () {
    test('Scenario: sign in succeeds, the token pair is stored', () async {
      final adapter = _FakeAdapter((o) async => (200, _envelope(_loginData())));
      final repo = repoWith(adapter);

      final result = await repo.login('  supervisor@kaossenja.test ', 'pw');

      expect(
        result,
        isA<Ok<AuthUser>>().having(
          (ok) => ok.value.tenantName,
          'tenantName',
          'Kaos Senja',
        ),
      );
      final sent = adapter.requests.single;
      expect(sent.path, '/api/v1/auth/login');
      expect(sent.headers['X-App-Client'], 'mmmart-app');
      expect(sent.headers.containsKey('Authorization'), isFalse);
      expect(sent.data, {
        'email': 'supervisor@kaossenja.test',
        'password': 'pw',
      });
      expect(await tokens.readAccessToken(), _access);
      expect(await tokens.readRefreshToken(), _refreshHex);
      expect(
        await tokens.readExpiresAt(),
        DateTime.utc(2026, 12, 18, 4, 55, 16, 366, 132),
      );
    });

    test('Scenario: wrong password gives Err with the server text, Request-ID '
        'stripped, and stores no tokens', () async {
      final adapter = _FakeAdapter(
        (o) async =>
            (401, _refusal(401, 'Email atau kata sandi salah$_requestId')),
      );
      final repo = repoWith(adapter);

      final result = await repo.login('supervisor@kaossenja.test', 'salah');

      expect(result, isA<Err<AuthUser>>());
      final failure = _failureOf(result);
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, 'Email atau kata sandi salah');
      expect(await tokens.readAccessToken(), isNull);
      expect(await tokens.readRefreshToken(), isNull);
      // A refused sign-in is not retried by the interceptor.
      expect(adapter.requests, hasLength(1));
    });

    test(
      'an account that is not a supervisor gives ServerFailure 403',
      () async {
        final adapter = _FakeAdapter(
          (o) async => (
            403,
            _refusal(
              403,
              'Akun ini tidak memiliki akses ke aplikasi ini$_requestId',
            ),
          ),
        );

        final failure = _failureOf(
          await repoWith(adapter).login('admin@kaossenja.test', 'pw'),
        );

        expect(failure, isA<ServerFailure>());
        expect((failure as ServerFailure).statusCode, 403);
        expect(
          failure.message,
          'Akun ini tidak memiliki akses ke aplikasi ini',
        );
      },
    );

    test('a 400 from the server keeps its Bahasa text', () async {
      final adapter = _FakeAdapter(
        (o) async => (400, _refusal(400, 'Format email tidak valid')),
      );

      final failure = _failureOf(
        await repoWith(adapter).login('bukan-email', 'pw'),
      );

      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Format email tidak valid');
    });

    test('offline sign-in gives NetworkFailure and stores nothing', () async {
      final adapter = _FakeAdapter((o) async {
        throw DioException.connectionError(
          requestOptions: o,
          reason: 'offline',
        );
      });

      final result = await repoWith(adapter)
          .login('supervisor@kaossenja.test', 'pw');

      expect(_failureOf(result), isA<NetworkFailure>());
      expect(await tokens.readAccessToken(), isNull);
    });

    test(
      'an answer that is not an envelope gives UnknownFailure, no throw',
      () async {
        final adapter = _FakeAdapter((o) async => (200, 'bukan amplop'));

        final result = await repoWith(adapter)
            .login('supervisor@kaossenja.test', 'pw');

        expect(_failureOf(result), isA<UnknownFailure>());
        expect(await tokens.readAccessToken(), isNull);
      },
    );

    test('a 200 whose user is missing stores no tokens', () async {
      final data = _loginData()..remove('user');
      final adapter = _FakeAdapter((o) async => (200, _envelope(data)));

      final result = await repoWith(adapter)
          .login('supervisor@kaossenja.test', 'pw');

      expect(_failureOf(result), isA<UnknownFailure>());
      expect(await tokens.readAccessToken(), isNull);
      expect(await tokens.readRefreshToken(), isNull);
    });
  });

  group('restore', () {
    test(
      'Scenario: nobody signed in gives Ok(null) without any request',
      () async {
        final adapter = _FakeAdapter((o) async => (200, _envelope(_meData())));
        final repo = repoWith(adapter);

        final result = await repo.restore();

        expect(result, isA<Ok<AuthUser?>>());
        expect((result as Ok<AuthUser?>).value, isNull);
        expect(adapter.requests, isEmpty);
      },
    );

    test(
      'a stored session is checked with /auth/me and returns the user',
      () async {
        tokens = InMemoryTokenStorage(accessToken: 'old', refreshToken: 'r1');
        final adapter = _FakeAdapter((o) async => (200, _envelope(_meData())));

        final result = await repoWith(adapter).restore();

        expect(
          result,
          isA<Ok<AuthUser?>>().having(
            (ok) => ok.value?.tenantName,
            'tenantName',
            'Kaos Senja',
          ),
        );
        expect(adapter.requests.single.path, '/api/v1/auth/me');
        expect(adapter.requests.single.headers['Authorization'], 'Bearer old');
        expect(await tokens.readRefreshToken(), 'r1');
      },
    );

    test(
      'offline with stored tokens gives NetworkFailure and keeps them',
      () async {
        tokens = InMemoryTokenStorage(accessToken: 'old', refreshToken: 'r1');
        final adapter = _FakeAdapter((o) async {
          throw DioException.connectionError(
            requestOptions: o,
            reason: 'offline',
          );
        });

        final result = await repoWith(adapter).restore();

        expect(_failureOf(result), isA<NetworkFailure>());
        expect(await tokens.readAccessToken(), 'old');
        expect(await tokens.readRefreshToken(), 'r1');
      },
    );

    test(
      'a session that cannot be renewed gives UnauthorizedFailure and clears '
      'the tokens',
      () async {
        tokens = InMemoryTokenStorage(accessToken: 'old', refreshToken: 'r1');
        final adapter = _FakeAdapter((o) async {
          if (o.path == '/api/v1/auth/refresh') {
            return (
              401,
              _refusal(401, 'Sesi sudah berakhir, silakan masuk kembali'),
            );
          }
          return (401, _refusal(401, 'Unauthorized'));
        });

        final result = await repoWith(adapter).restore();

        expect(_failureOf(result), isA<UnauthorizedFailure>());
        expect(await tokens.readAccessToken(), isNull);
        expect(await tokens.readRefreshToken(), isNull);
      },
    );
  });

  group('logout', () {
    test(
      'Scenario: sign out revokes the refresh token and clears the device',
      () async {
        tokens = InMemoryTokenStorage(accessToken: 'old', refreshToken: 'r1');
        final adapter = _FakeAdapter((o) async => (200, _envelope(null)));
        final repo = repoWith(adapter);

        await repo.logout();

        final sent = adapter.requests.single;
        expect(sent.path, '/api/v1/auth/logout');
        expect(sent.data, {'refresh_token': 'r1'});
        expect(await tokens.readAccessToken(), isNull);
        expect(await tokens.readRefreshToken(), isNull);
      },
    );

    test(
      'a server error on logout still clears the tokens and does not throw',
      () async {
        tokens = InMemoryTokenStorage(accessToken: 'old', refreshToken: 'r1');
        final adapter = _FakeAdapter(
          (o) async => (500, _refusal(500, 'Kesalahan server')),
        );

        await repoWith(adapter).logout();

        expect(await tokens.readAccessToken(), isNull);
        expect(await tokens.readRefreshToken(), isNull);
      },
    );

    test(
      'Scenario: No network: signing out offline still clears the device',
      () async {
        tokens = InMemoryTokenStorage(accessToken: 'old', refreshToken: 'r1');
        final adapter = _FakeAdapter((o) async {
          throw DioException.connectionError(
            requestOptions: o,
            reason: 'offline',
          );
        });

        await repoWith(adapter).logout();

        expect(await tokens.readAccessToken(), isNull);
        expect(await tokens.readRefreshToken(), isNull);
      },
    );

    test('without a stored refresh token no request is sent and the device is '
        'cleared', () async {
      tokens = InMemoryTokenStorage(accessToken: 'old');
      final adapter = _FakeAdapter((o) async => (200, _envelope(null)));

      await repoWith(adapter).logout();

      expect(adapter.requests, isEmpty);
      expect(await tokens.readAccessToken(), isNull);
    });
  });
}
