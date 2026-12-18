import 'package:material_ui/material_ui.dart';

/// The MMMart logo, unaltered. Place it on a light surface.
class MmmartLogo extends StatelessWidget {
  const MmmartLogo({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/mmmart-long.png',
      width: width,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'MMMart',
    );
  }
}
