import 'package:material_ui/material_ui.dart';

import 'glass_surface.dart';

/// A translucent white row (no blur) that can be tapped, at least 48dp high.
class TappableCard extends StatelessWidget {
  const TappableCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(20));
    return GlassSurface(
      borderRadius: radius,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
