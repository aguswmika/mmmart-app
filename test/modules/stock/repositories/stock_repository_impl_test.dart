import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/stock/entities/product_detail.dart';
import 'package:mmmart_app/modules/stock/entities/product_summary.dart';
import 'package:mmmart_app/modules/stock/entities/variant_ref.dart';
import 'package:mmmart_app/modules/stock/repositories/stock_repository_impl.dart';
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

const _requestId = ' [Request-ID: 01a28773-8817-71eb-bd56-edd86056cf9c]';
const _productId = '01a28773-38cf-720b-8538-fd4e1c7d6375';

Map<String, Object?> _summaryItem() => {
  'id': _productId,
  'name': 'Kaos Senja Logo',
  'color_count': 2,
  'size_count': 4,
  'booth': 24,
  'warehouse': 42,
  'thumb_url': '/api/v1/photos/01a28773-38d2-7671-a88e-748a372a0199/thumb',
};

Map<String, Object?> _detailData() => {
  'id': _productId,
  'name': 'Kaos Senja Logo',
  'variants': [
    {
      'id': '01a28773-38d1-75d5-a5f0-034241d23254',
      'sku': 'KS-HTM-S',
      'color': 'Hitam',
      'size': 'S',
      'price': 125000,
      'booth': 5,
      'warehouse': 0,
      'photo_url': '/api/v1/photos/01a28773-38d2-7671-a88e-748a372a0199',
      'thumb_url': '/api/v1/photos/01a28773-38d2-7671-a88e-748a372a0199/thumb',
    },
    {
      'id': '01a28773-38d1-7d10-9520-ff281a0c1517',
      'sku': 'KS-PTH-M',
      'color': 'Putih',
      'size': 'M',
      'price': 120000,
      'booth': 7,
      'warehouse': 0,
      'photo_url': '/api/v1/photos/01a28773-4506-74fb-98ce-a3096e37d255',
      'thumb_url': '/api/v1/photos/01a28773-4506-74fb-98ce-a3096e37d255/thumb',
    },
  ],
};

Failure _failureOf<T>(Result<T> result) => switch (result) {
  Err<T>(:final failure) => failure,
  Ok<T>() => fail('expected Err, got Ok'),
};

void main() {
  late InMemoryTokenStorage tokens;
  late SessionExpiredNotifier notifier;

  setUp(() {
    tokens = InMemoryTokenStorage(accessToken: 'token-1', refreshToken: 'r1');
    notifier = SessionExpiredNotifier();
  });

  tearDown(() async {
    await notifier.dispose();
  });

  StockRepositoryImpl repoWith(_FakeAdapter adapter) {
    final client = ApiClient(
      config: ApiConfig('https://api.test'),
      tokens: tokens,
      sessionExpired: notifier,
      adapter: adapter,
    );
    return StockRepositoryImpl(client.dio);
  }

  group('listProducts', () {
    test('Scenario: list maps each item and keeps the server order', () async {
      final second = _summaryItem()
        ..['id'] = 'prod-2'
        ..['name'] = 'Tas Kanvas Senja';
      final adapter = _FakeAdapter(
        (o) async => (200, _envelope([_summaryItem(), second])),
      );

      final result = await repoWith(adapter).listProducts();

      expect(adapter.requests.single.path, '/api/v1/products');
      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer token-1',
      );
      final list = (result as Ok<List<ProductSummary>>).value;
      expect(list.map((p) => p.name), ['Kaos Senja Logo', 'Tas Kanvas Senja']);
      expect(list.first.booth, 24);
    });

    test('a tenant without products gives Ok with an empty list', () async {
      final adapter = _FakeAdapter((o) async => (200, _envelope(<Object?>[])));

      final result = await repoWith(adapter).listProducts();

      expect((result as Ok<List<ProductSummary>>).value, isEmpty);
    });

    test(
      'an item missing a total gives Err(UnknownFailure), never a zero total',
      () async {
        final broken = _summaryItem()..remove('booth');
        final adapter = _FakeAdapter((o) async => (200, _envelope([broken])));

        final result = await repoWith(adapter).listProducts();

        expect(result, isA<Err<List<ProductSummary>>>());
        expect(_failureOf(result), isA<UnknownFailure>());
      },
    );

    test('offline gives Err(NetworkFailure)', () async {
      final adapter = _FakeAdapter((o) async {
        throw DioException.connectionTimeout(
          requestOptions: o,
          timeout: const Duration(seconds: 15),
        );
      });

      final result = await repoWith(adapter).listProducts();

      expect(_failureOf(result), isA<NetworkFailure>());
    });

    test(
      'a 500 with a server message gives ServerFailure with that text',
      () async {
        final adapter = _FakeAdapter(
          (o) async =>
              (500, _refusal(500, 'Basis data sedang sibuk$_requestId')),
        );

        final failure = _failureOf(await repoWith(adapter).listProducts());

        expect(failure, isA<ServerFailure>());
        expect((failure as ServerFailure).statusCode, 500);
        expect(failure.message, 'Basis data sedang sibuk');
      },
    );
  });

  group('getProduct', () {
    test(
      'Scenario: opening a product maps its variants in the server order',
      () async {
        final adapter = _FakeAdapter(
          (o) async => (200, _envelope(_detailData())),
        );

        final result = await repoWith(adapter).getProduct(_productId);

        expect(adapter.requests.single.path, '/api/v1/products/$_productId');
        final detail = (result as Ok<ProductDetail>).value;
        expect(detail.variants.map((v) => v.sku), ['KS-HTM-S', 'KS-PTH-M']);
        expect(detail.variants.first.photoUrl, isNotNull);
      },
    );

    test('Scenario: unknown or other tenant product gives NotFoundFailure with '
        'the server text, Request-ID stripped', () async {
      final adapter = _FakeAdapter(
        (o) async => (404, _refusal(404, 'Produk tidak ditemukan$_requestId')),
      );

      final result = await repoWith(adapter).getProduct('tidak-ada');

      expect(result, isA<Err<ProductDetail>>());
      final failure = _failureOf(result);
      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'Produk tidak ditemukan');
    });

    test('Scenario: No network: a product opened offline gives NetworkFailure, '
        'not zeros', () async {
      final adapter = _FakeAdapter((o) async {
        throw DioException.connectionError(
          requestOptions: o,
          reason: 'offline',
        );
      });

      final result = await repoWith(adapter).getProduct(_productId);

      expect(result, isA<Err<ProductDetail>>());
      expect(_failureOf(result), isA<NetworkFailure>());
    });

    test(
      'a 500 without a message gives ServerFailure with the default text',
      () async {
        final adapter = _FakeAdapter((o) async => (500, {'data': null}));

        final failure = _failureOf(
          await repoWith(adapter).getProduct(_productId),
        );

        expect(failure, isA<ServerFailure>());
        expect(failure.message, 'Server bermasalah. Coba lagi.');
      },
    );

    test(
      'a session that cannot be renewed gives UnauthorizedFailure',
      () async {
        tokens = InMemoryTokenStorage(accessToken: 'token-1');
        final adapter = _FakeAdapter(
          (o) async => (401, _refusal(401, 'Unauthorized')),
        );

        final failure = _failureOf(
          await repoWith(adapter).getProduct(_productId),
        );

        expect(failure, isA<UnauthorizedFailure>());
      },
    );

    test('an answer with a malformed variant gives UnknownFailure', () async {
      final data = _detailData()..['variants'] = <Object?>['bukan objek'];
      final adapter = _FakeAdapter((o) async => (200, _envelope(data)));

      final result = await repoWith(adapter).getProduct(_productId);

      expect(_failureOf(result), isA<UnknownFailure>());
    });
  });

  group('findBySku', () {
    test(
      'Scenario: a typed SKU is trimmed and resolves to product and variant',
      () async {
        final adapter = _FakeAdapter(
          (o) async => (
            200,
            _envelope({
              'product_id': _productId,
              'variant_id': '01a28773-38d0-768c-a309-6f2d1f1b4a35',
            }),
          ),
        );

        final result = await repoWith(adapter).findBySku('  KS-HTM-M  ');

        expect(
          adapter.requests.single.path,
          '/api/v1/variants/by-sku/KS-HTM-M',
        );
        expect(
          (result as Ok<VariantRef>).value.variantId,
          '01a28773-38d0-768c-a309-6f2d1f1b4a35',
        );
      },
    );

    test(
      'Scenario: unknown code gives NotFoundFailure with the SKU text',
      () async {
        final adapter = _FakeAdapter(
          (o) async => (404, _refusal(404, 'SKU tidak ditemukan$_requestId')),
        );

        final failure = _failureOf(await repoWith(adapter).findBySku('XX-000'));

        expect(failure, isA<NotFoundFailure>());
        expect(failure.message, 'SKU tidak ditemukan');
      },
    );

    test('offline gives NetworkFailure', () async {
      final adapter = _FakeAdapter((o) async {
        throw DioException.connectionError(
          requestOptions: o,
          reason: 'offline',
        );
      });

      final failure = _failureOf(await repoWith(adapter).findBySku('KS-HTM-M'));

      expect(failure, isA<NetworkFailure>());
    });
  });
}
