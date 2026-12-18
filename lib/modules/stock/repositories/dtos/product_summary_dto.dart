import '../../entities/product_summary.dart';

class ProductSummaryDto {
  const ProductSummaryDto({
    required this.id,
    required this.name,
    required this.colorCount,
    required this.sizeCount,
    required this.booth,
    required this.warehouse,
    this.thumbUrl,
  });

  /// Throws if a field is missing or of the wrong type; the repository maps it.
  factory ProductSummaryDto.fromJson(Map<String, dynamic> json) =>
      ProductSummaryDto(
        id: json['id'] as String,
        name: json['name'] as String,
        colorCount: json['color_count'] as int,
        sizeCount: json['size_count'] as int,
        booth: json['booth'] as int,
        warehouse: json['warehouse'] as int,
        thumbUrl: json['thumb_url'] as String?,
      );

  final String id;
  final String name;
  final int colorCount;
  final int sizeCount;
  final int booth;
  final int warehouse;
  final String? thumbUrl;

  ProductSummary toEntity() => ProductSummary(
    id: id,
    name: name,
    colorCount: colorCount,
    sizeCount: sizeCount,
    booth: booth,
    warehouse: warehouse,
    thumbUrl: thumbUrl,
  );
}
