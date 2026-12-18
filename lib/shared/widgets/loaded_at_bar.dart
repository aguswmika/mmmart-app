import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// "14.32" style clock text (HH:mm) for [time].
String formatClock(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// "Dimuat pukul HH:mm" with a refresh button. [loadedAt] null hides the time.
class LoadedAtBar extends StatelessWidget {
  const LoadedAtBar({
    super.key,
    required this.loadedAt,
    required this.onRefresh,
  });

  final DateTime? loadedAt;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final at = loadedAt;
    return Row(
      children: [
        Expanded(
          child: Text(
            at == null ? '' : 'Dimuat pukul ${formatClock(at)}',
            style: const TextStyle(color: AppColors.muted, fontSize: 14),
          ),
        ),
        IconButton(
          tooltip: 'Muat ulang',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.refresh),
          onPressed: onRefresh,
        ),
      ],
    );
  }
}
