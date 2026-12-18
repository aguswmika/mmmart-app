import '../../entities/variant.dart';

/// Colour text; an empty colour reads "Tanpa warna".
String colorLabel(String color) => color.isEmpty ? 'Tanpa warna' : color;

/// "Putih / L"; either part left out when empty; "Tanpa varian" when both are.
String variantLabel(Variant v) {
  final parts = [v.color, v.size].where((s) => s.isNotEmpty);
  return parts.isEmpty ? 'Tanpa varian' : parts.join(' / ');
}
