import 'variant.dart';

/// A product with its variants in the server's order. The server groups
/// variants by colour (one run per colour) and ranks sizes inside a colour, so
/// nothing here re-sorts.
class ProductDetail {
  const ProductDetail({
    required this.id,
    required this.name,
    required this.variants,
  });

  final String id;
  final String name;
  final List<Variant> variants;

  /// Distinct colours in first-seen order; may contain `''`.
  List<String> get colors {
    final seen = <String>{};
    return [
      for (final v in variants)
        if (seen.add(v.color)) v.color,
    ];
  }

  /// Variants of [color] in the server's order.
  List<Variant> variantsOf(String color) => [
    for (final v in variants)
      if (v.color == color) v,
  ];

  /// The variant with [id], or null.
  Variant? variantById(String id) {
    for (final v in variants) {
      if (v.id == id) return v;
    }
    return null;
  }
}
