import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'status_tag.dart';

/// Plain input for one size row.
class SizeRowData {
  const SizeRowData({
    required this.id,
    required this.size,
    required this.booth,
    required this.warehouse,
  });

  final String id;
  final String size;
  final int booth;
  final int warehouse;
}

/// One row per size, in the order given. The row with [highlightedSizeId] is marked.
class SizeList extends StatelessWidget {
  const SizeList({super.key, required this.rows, this.highlightedSizeId});

  final List<SizeRowData> rows;
  final String? highlightedSizeId;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _HeaderRow(),
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(),
          _SizeRow(data: rows[i], highlighted: rows[i].id == highlightedSizeId),
        ],
      ],
    );
  }
}

const _sizeWidth = 56.0;
const _boothWidth = 64.0;
const _warehouseWidth = 64.0;

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.muted, fontSize: 13);
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text('Ukuran', style: style)),
          SizedBox(
            width: _boothWidth,
            child: Text('Booth', style: style, textAlign: TextAlign.end),
          ),
          SizedBox(
            width: _warehouseWidth,
            child: Text('Gudang', style: style, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _SizeRow extends StatelessWidget {
  const _SizeRow({required this.data, required this.highlighted});

  final SizeRowData data;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final boothColor = data.booth <= 0 ? AppColors.alert : AppColors.ink;
    return Semantics(
      container: true,
      selected: highlighted,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: highlighted ? AppColors.line : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: _sizeWidth,
                  child: Text(
                    data.size,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusTag(boothQty: data.booth),
                        if (highlighted) const _SelectedMark(),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: _boothWidth,
                  child: Text(
                    '${data.booth}',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: boothColor,
                    ),
                  ),
                ),
                SizedBox(
                  width: _warehouseWidth,
                  child: Text(
                    '${data.warehouse}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Non-colour cue for the marked row: a check and the word "Dipilih".
class _SelectedMark extends StatelessWidget {
  const _SelectedMark();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle, size: 16, color: AppColors.ink),
        SizedBox(width: 4),
        Text(
          'Dipilih',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}
