/// Result of a SKU lookup: where to open the product and which size to mark.
class VariantRef {
  const VariantRef({required this.productId, required this.variantId});

  final String productId;
  final String variantId;
}
