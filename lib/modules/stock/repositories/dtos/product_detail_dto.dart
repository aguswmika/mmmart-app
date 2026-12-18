import '../../entities/product_detail.dart';
import '../../entities/variant.dart';

class VariantDto {
  const VariantDto({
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

  factory VariantDto.fromJson(Map<String, dynamic> json) => VariantDto(
    id: json['id'] as String,
    sku: json['sku'] as String,
    color: (json['color'] as String?) ?? '',
    size: (json['size'] as String?) ?? '',
    price: json['price'] as int,
    booth: json['booth'] as int,
    warehouse: json['warehouse'] as int,
    photoUrl: json['photo_url'] as String?,
    thumbUrl: json['thumb_url'] as String?,
  );

  final String id;
  final String sku;
  final String color;
  final String size;
  final int price;
  final int booth;
  final int warehouse;
  final String? photoUrl;
  final String? thumbUrl;

  Variant toEntity() => Variant(
    id: id,
    sku: sku,
    color: color,
    size: size,
    price: price,
    booth: booth,
    warehouse: warehouse,
    photoUrl: photoUrl,
    thumbUrl: thumbUrl,
  );
}

class ProductDetailDto {
  const ProductDetailDto({
    required this.id,
    required this.name,
    required this.variants,
  });

  factory ProductDetailDto.fromJson(Map<String, dynamic> json) =>
      ProductDetailDto(
        id: json['id'] as String,
        name: json['name'] as String,
        variants: [
          for (final v in json['variants'] as List<dynamic>)
            VariantDto.fromJson(v as Map<String, dynamic>),
        ],
      );

  final String id;
  final String name;
  final List<VariantDto> variants;

  /// Keeps the server's variant order.
  ProductDetail toEntity() => ProductDetail(
    id: id,
    name: name,
    variants: [for (final v in variants) v.toEntity()],
  );
}
