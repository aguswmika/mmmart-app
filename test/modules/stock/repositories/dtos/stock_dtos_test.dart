import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/stock/repositories/dtos/product_detail_dto.dart';
import 'package:mmmart_app/modules/stock/repositories/dtos/product_summary_dto.dart';
import 'package:mmmart_app/modules/stock/repositories/dtos/variant_ref_dto.dart';

/// One item of `GET /api/v1/products`, copied from mobile-api.md.
Map<String, dynamic> contractProductItem() => {
  'id': '01a28773-38cf-720b-8538-fd4e1c7d6375',
  'name': 'Kaos Senja Logo',
  'color_count': 2,
  'size_count': 4,
  'booth': 24,
  'warehouse': 42,
  'thumb_url': '/api/v1/photos/01a28773-38d2-7671-a88e-748a372a0199/thumb',
};

/// `data` of `GET /api/v1/products/{id}`: the two variants of the contract
/// example plus two more, in the server's order (colour runs, sizes ranked).
Map<String, dynamic> contractProductDetail() => {
  'id': '01a28773-38cf-720b-8538-fd4e1c7d6375',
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
      'id': '01a28773-38d1-7000-0000-000000000002',
      'sku': 'KS-HTM-XL',
      'color': 'Hitam',
      'size': 'XL',
      'price': 125000,
      'booth': 0,
      'warehouse': 9,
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
    {
      'id': '01a28773-38d1-7000-0000-000000000004',
      'sku': 'KS-PTH-2XL',
      'color': 'Putih',
      'size': '2XL',
      'price': 120000,
      'booth': 12,
      'warehouse': 3,
      'photo_url': null,
      'thumb_url': null,
    },
  ],
};

void main() {
  group('ProductSummaryDto', () {
    test('Contract: list item maps totals and the cover thumbnail path', () {
      final entity = ProductSummaryDto.fromJson(contractProductItem())
          .toEntity();

      expect(entity.id, '01a28773-38cf-720b-8538-fd4e1c7d6375');
      expect(entity.name, 'Kaos Senja Logo');
      expect(entity.colorCount, 2);
      expect(entity.sizeCount, 4);
      expect(entity.booth, 24);
      expect(entity.warehouse, 42);
      expect(
        entity.thumbUrl,
        '/api/v1/photos/01a28773-38d2-7671-a88e-748a372a0199/thumb',
      );
    });

    test('a null thumb_url (product without photo) maps to null', () {
      final json = contractProductItem()..['thumb_url'] = null;

      expect(ProductSummaryDto.fromJson(json).toEntity().thumbUrl, isNull);
    });

    test('an absent thumb_url maps to null', () {
      final json = contractProductItem()..remove('thumb_url');

      expect(ProductSummaryDto.fromJson(json).toEntity().thumbUrl, isNull);
    });

    test('a zero booth quantity is kept as 0, not dropped', () {
      final json = contractProductItem()..['booth'] = 0;

      expect(ProductSummaryDto.fromJson(json).toEntity().booth, 0);
    });

    test(
      'a missing color_count throws, so the repository maps it to failure',
      () {
        final json = contractProductItem()..remove('color_count');

        expect(
          () => ProductSummaryDto.fromJson(json),
          throwsA(isA<TypeError>()),
        );
      },
    );

    test('a null booth throws instead of becoming zero', () {
      final json = contractProductItem()..['booth'] = null;

      expect(() => ProductSummaryDto.fromJson(json), throwsA(isA<TypeError>()));
    });
  });

  group('ProductDetailDto', () {
    test('Contract: detail maps variants in the server order', () {
      final entity = ProductDetailDto.fromJson(contractProductDetail())
          .toEntity();

      expect(entity.name, 'Kaos Senja Logo');
      expect(entity.variants.map((v) => v.sku), [
        'KS-HTM-S',
        'KS-HTM-XL',
        'KS-PTH-M',
        'KS-PTH-2XL',
      ]);
      final first = entity.variants.first;
      expect(first.price, 125000);
      expect(first.booth, 5);
      expect(first.warehouse, 0);
      expect(
        first.photoUrl,
        '/api/v1/photos/01a28773-38d2-7671-a88e-748a372a0199',
      );
    });

    test(
      'a null colour and size become empty strings (UI picks the label)',
      () {
        final json = contractProductDetail();
        (json['variants'] as List)[0] = {
          ...(json['variants'] as List)[0] as Map<String, dynamic>,
          'color': null,
          'size': null,
        };

        final first = ProductDetailDto.fromJson(json).toEntity().variants.first;

        expect(first.color, '');
        expect(first.size, '');
      },
    );

    test('absent colour and size keys become empty strings', () {
      final json = contractProductDetail();
      final variant =
          Map<String, dynamic>.of(
              (json['variants'] as List)[1] as Map<String, dynamic>,
            )
            ..remove('color')
            ..remove('size');
      (json['variants'] as List)[1] = variant;

      final second = ProductDetailDto.fromJson(json).toEntity().variants[1];

      expect(second.color, '');
      expect(second.size, '');
    });

    test('null photo_url and thumb_url map to null', () {
      final last = ProductDetailDto.fromJson(contractProductDetail())
          .toEntity()
          .variants
          .last;

      expect(last.photoUrl, isNull);
      expect(last.thumbUrl, isNull);
    });

    test('a zero warehouse quantity is kept as 0', () {
      final json = contractProductDetail();
      final variant = (json['variants'] as List)[0] as Map<String, dynamic>;
      variant['warehouse'] = 0;

      final first = ProductDetailDto.fromJson(json).toEntity().variants.first;

      expect(first.warehouse, 0);
    });

    test('a variant without a price throws instead of defaulting', () {
      final json = contractProductDetail();
      final variant = (json['variants'] as List)[0] as Map<String, dynamic>;
      variant.remove('price');

      expect(() => ProductDetailDto.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('a missing variants list throws', () {
      final json = contractProductDetail()..remove('variants');

      expect(() => ProductDetailDto.fromJson(json), throwsA(isA<TypeError>()));
    });
  });

  group('VariantRefDto', () {
    test('Contract: SKU lookup maps product and variant ids', () {
      final ref = VariantRefDto.fromJson({
        'product_id': '01a28773-38cf-720b-8538-fd4e1c7d6375',
        'variant_id': '01a28773-38d0-768c-a309-6f2d1f1b4a35',
      }).toEntity();

      expect(ref.productId, '01a28773-38cf-720b-8538-fd4e1c7d6375');
      expect(ref.variantId, '01a28773-38d0-768c-a309-6f2d1f1b4a35');
    });

    test('a missing variant_id throws', () {
      expect(
        () => VariantRefDto.fromJson({
          'product_id': '01a28773-38cf-720b-8538-fd4e1c7d6375',
        }),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
