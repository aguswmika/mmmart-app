/// One row of the product list, with totals over all variants.
class ProductSummary {
  const ProductSummary({
    required this.id,
    required this.name,
    required this.colorCount,
    required this.sizeCount,
    required this.booth,
    required this.warehouse,
    this.thumbUrl,
  });

  final String id;
  final String name;
  final int colorCount;
  final int sizeCount;
  final int booth;
  final int warehouse;

  /// Server path of the cover thumbnail, or null when the product has no photo.
  final String? thumbUrl;
}
