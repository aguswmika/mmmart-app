/// One size and colour of a product. [color] and [size] are `''` when the
/// variant has none; the UI chooses what to show then.
class Variant {
  const Variant({
    required this.id,
    required this.sku,
    required this.color,
    required this.size,
    required this.price,
    required this.booth,
    required this.warehouse,
    this.photoUrl,
    this.thumbUrl,
  });

  final String id;
  final String sku;
  final String color;
  final String size;

  /// Whole rupiah per piece, for display only.
  final int price;
  final int booth;
  final int warehouse;

  /// Server paths, or null when there is no photo.
  final String? photoUrl;
  final String? thumbUrl;
}
