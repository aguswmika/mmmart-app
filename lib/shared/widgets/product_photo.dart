import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Product picture from [url] (sent with [headers], e.g. Authorization), with a
/// placeholder icon when there is no url or loading fails.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.url,
    this.headers,
    this.size = 72,
  });

  final String? url;
  final Map<String, String>? headers;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final address = url;
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: size,
        height: size,
        child: address == null || address.isEmpty
            ? _placeholder()
            : Image.network(
                address,
                headers: headers,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => _placeholder(),
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : _placeholder(),
              ),
      ),
    );
  }

  Widget _placeholder() => ColoredBox(
    color: AppColors.line,
    child: Center(
      child: Icon(
        Icons.checkroom_outlined,
        size: size * 0.5,
        color: AppColors.muted,
        semanticLabel: 'Tidak ada foto',
      ),
    ),
  );
}
