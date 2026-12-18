import '../../entities/variant_ref.dart';

class VariantRefDto {
  const VariantRefDto({required this.productId, required this.variantId});

  factory VariantRefDto.fromJson(Map<String, dynamic> json) => VariantRefDto(
    productId: json['product_id'] as String,
    variantId: json['variant_id'] as String,
  );

  final String productId;
  final String variantId;

  VariantRef toEntity() =>
      VariantRef(productId: productId, variantId: variantId);
}
