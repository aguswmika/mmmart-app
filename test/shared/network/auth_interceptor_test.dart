import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/network/api_client.dart';
import 'package:mmmart_app/shared/network/api_config.dart';
import 'package:mmmart_app/shared/network/failure_mapper.dart';
import 'package:mmmart_app/shared/network/session_expired_notifier.dart';
import 'package:mmmart_app/shared/storage/token_storage.dart';

typedef _Handler = Future<(int, Object?)> Function(RequestOptions options);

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

Map<String, Object?> _ok(Object? data) => {
  'data': data,
  'is_error': false,
  'http_status': 200,
};

Map<String, Object?> _error(int status, String message) => {
  'data': null,
  'is_error': true,
  'http_status': status,
  'message': message,
};

void main() {
  late InMemoryTokenStorage tokens;
  late SessionExpiredNotifier notifier;
  late int expiredCount;

  setUp(() {
    tokens = InMemoryTokenStorage(
      accessToken: 'old',
      refreshToken: 'refresh-1',
    );
    notifier = SessionExpiredNotifier();
    expiredCount = 0;
    notifier.stream.listen((_) => expiredCount++);
  });

  ApiClient clientFor(_FakeAdapter adapter) => ApiClient(
    config: ApiConfig('https://api.test'),
    tokens: tokens,
    sessionExpired: notifier,
    adapter: adapter,
  );

  test('three parallel 401s trigger one refresh and all are retried', () async {
    var refreshCalls = 0;
    final adapter = _FakeAdapter((o) async {
      if (o.path == ApiPaths.refresh) {
        refreshCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 30));
        return (
          200,
          _ok({
            'access_token': 'new',
            'refresh_token': 'refresh-2',
            'expires_at': '2026-12-18T04:55:45.750889636Z',
            'token_type': 'Bearer',
          }),
        );
      }
      if (o.headers['Authorization'] == 'Bearer new') {
        return (200, _ok(o.path));
      }
      return (401, _error(401, 'Unauthorized [Request-ID: x]'));
    });
    final dio = clientFor(adapter).dio;

    final responses = await Future.wait([
      dio.get<dynamic>('/api/v1/products'),
      dio.get<dynamic>('/api/v1/products/1'),
      dio.get<dynamic>('/api/v1/products/2'),
    ]);

    expect(refreshCalls, 1);
    expect(responses.map((r) => r.statusCode), [200, 200, 200]);
    expect(await tokens.readAccessToken(), 'new');
    expect(await tokens.readRefreshToken(), 'refresh-2');
    expect(await tokens.readExpiresAt(), isNotNull);
    expect(expiredCount, 0);
    final refreshReq = adapter.requests.firstWhere(
      (r) => r.path == ApiPaths.refresh,
    );
    expect(refreshReq.headers.containsKey('Authorization'), isFalse);
    expect(refreshReq.headers['X-App-Client'], 'mmmart-app');
  });

  test(
    'refresh refused: tokens cleared, session expired, 401 mapped',
    () async {
      var refreshCalls = 0;
      final adapter = _FakeAdapter((o) async {
        if (o.path == ApiPaths.refresh) {
          refreshCalls++;
          return (
            401,
            _error(401, 'Sesi sudah berakhir, silakan masuk kembali'),
          );
        }
        return (401, _error(401, 'Unauthorized'));
      });
      final dio = clientFor(adapter).dio;

      final results = await Future.wait([
        dio
            .get<dynamic>('/api/v1/products')
            .then<Object>((r) => r)
            .catchError((Object e) => e),
        dio
            .get<dynamic>('/api/v1/products/1')
            .then<Object>((r) => r)
            .catchError((Object e) => e),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(refreshCalls, 1);
      expect(await tokens.readAccessToken(), isNull);
      expect(await tokens.readRefreshToken(), isNull);
      expect(expiredCount, 1);
      for (final r in results) {
        expect(r, isA<DioException>());
        expect(mapDioException(r as DioException), isA<UnauthorizedFailure>());
      }
    },
  );

  test('network error during refresh keeps the tokens', () async {
    final adapter = _FakeAdapter((o) async {
      if (o.path == ApiPaths.refresh) {
        throw DioException.connectionError(
          requestOptions: o,
          reason: 'offline',
        );
      }
      return (401, _error(401, 'Unauthorized'));
    });
    final dio = clientFor(adapter).dio;

    await expectLater(
      dio.get<dynamic>('/api/v1/products'),
      throwsA(
        isA<DioException>().having(
          (e) => mapDioException(e),
          'failure',
          isA<NetworkFailure>(),
        ),
      ),
    );
    expect(await tokens.readRefreshToken(), 'refresh-1');
    expect(expiredCount, 0);
  });

  test('login 401 is not refreshed and keeps the server message', () async {
    final adapter = _FakeAdapter(
      (o) async =>
          (401, _error(401, 'Email atau kata sandi salah [Request-ID: a]')),
    );
    final dio = clientFor(adapter).dio;

    try {
      await dio.post<dynamic>(ApiPaths.login, data: {'email': 'a'});
      fail('should throw');
    } on DioException catch (e) {
      final failure = mapDioException(e);
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, 'Email atau kata sandi salah');
    }
    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.headers.containsKey('Authorization'), false);
  });
}
