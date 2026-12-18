import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Stock tag for a booth quantity: 0 is "Habis", 1 to 5 is "Menipis",
/// more shows nothing. Always written out, never colour only.
class StatusTag extends StatelessWidget {
  const StatusTag({super.key, required this.boothQty});

  final int boothQty;

  static const int lowThreshold = 5;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color background;
    final Color foreground;
    if (boothQty <= 0) {
      label = 'Habis';
      background = AppColors.empty;
      foreground = AppColors.emptyInk;
    } else if (boothQty <= lowThreshold) {
      label = 'Menipis';
      background = AppColors.low;
      foreground = AppColors.lowInk;
    } else {
      return const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            color: foreground,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
