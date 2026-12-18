import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A translucent white surface (about 82%), without blur by default.
///
/// With [blur] true it uses [BackdropFilter.grouped]; the caller must provide a
/// [BackdropGroup] above it. Use blur only for small fixed surfaces such as the
/// bottom navigation, never inside a scrolling list item.
/// When high contrast is on, the surface is solid and never blurred.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadius.card)),
    this.blur = false,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius borderRadius;
  final bool blur;

  /// Overrides the surface colour (alpha is ignored in high contrast).
  final Color? color;

  static const double opacity = 0.82;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final base = color ?? AppColors.white;
    final fill = highContrast
        ? base.withValues(alpha: 1)
        : base.withValues(alpha: opacity);

    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: borderRadius,
        border: highContrast ? Border.all(color: AppColors.line) : null,
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );

    if (!blur || highContrast) return box;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter.grouped(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: box,
      ),
    );
  }
}
