import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/stock/entities/product_detail.dart';
import 'package:mmmart_app/modules/stock/entities/variant.dart';

Variant _v(String id, String color, String size, {int booth = 1}) => Variant(
  id: id,
  sku: 'SKU-$id',
  color: color,
  size: size,
  price: 125000,
  booth: booth,
  warehouse: 0,
);

void main() {
  group('ProductDetail grouping by colour', () {
    test(
      'colours keep the server order (first seen), nothing is re-sorted',
      () {
        // Server order: Hitam before Putih, and Putih before Abu-abu even
        // though Abu-abu sorts first alphabetically.
        final detail = ProductDetail(
          id: 'p',
          name: 'Kaos',
          variants: [
            _v('1', 'Hitam', 'S'),
            _v('2', 'Putih', 'M'),
            _v('3', 'Abu-abu', 'L'),
          ],
        );

        expect(detail.colors, ['Hitam', 'Putih', 'Abu-abu']);
      },
    );

    test('variantsOf keeps the server order inside a colour', () {
      // Sizes are not alphabetical here (3XL before XS): the entity must keep
      // the server's sequence rather than sorting it.
      final detail = ProductDetail(
        id: 'p',
        name: 'Kaos',
        variants: [
          _v('1', 'Hitam', '3XL'),
          _v('2', 'Hitam', 'XS'),
          _v('3', 'Putih', 'M'),
        ],
      );

      expect(detail.variantsOf('Hitam').map((v) => v.size), ['3XL', 'XS']);
    });

    test('Scenario: seven sizes XS to 3XL stay in order inside one colour', () {
      const sizes = ['XS', 'S', 'M', 'L', 'XL', '2XL', '3XL'];
      final detail = ProductDetail(
        id: 'p',
        name: 'Kaos',
        variants: [
          for (final s in sizes) _v('hitam-$s', 'Hitam', s),
          for (final s in sizes) _v('putih-$s', 'Putih', s),
        ],
      );

      expect(detail.variantsOf('Hitam').map((v) => v.size).toList(), sizes);
      expect(detail.variantsOf('Hitam'), hasLength(7));
      expect(detail.variantsOf('Putih').map((v) => v.size).toList(), sizes);
    });

    test(
      'an empty colour is its own group and is kept as the empty string',
      () {
        final detail = ProductDetail(
          id: 'p',
          name: 'Stiker',
          variants: [_v('1', '', ''), _v('2', 'Krem', 'S')],
        );

        expect(detail.colors, ['', 'Krem']);
        expect(detail.variantsOf(''), hasLength(1));
      },
    );

    test('variantsOf an unknown colour gives an empty list', () {
      final detail = ProductDetail(
        id: 'p',
        name: 'Kaos',
        variants: [_v('1', 'Hitam', 'S')],
      );

      expect(detail.variantsOf('Biru'), isEmpty);
    });

    test('variantById finds the variant, or null when absent', () {
      final detail = ProductDetail(
        id: 'p',
        name: 'Kaos',
        variants: [_v('a', 'Hitam', 'S'), _v('b', 'Putih', 'M')],
      );

      expect(detail.variantById('b')?.color, 'Putih');
      expect(detail.variantById('zzz'), isNull);
    });
  });
}
