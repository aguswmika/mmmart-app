import 'variant.dart';

/// A variant that is empty or low at the booth.
class RestockItem {
  const RestockItem({
    required this.productId,
    required this.productName,
    required this.variant,
  });

  /// At or below this many at the booth a variant is listed.
  static const lowThreshold = 5;

  final String productId;
  final String productName;
  final Variant variant;

  bool get isOut => variant.booth <= 0;
}
