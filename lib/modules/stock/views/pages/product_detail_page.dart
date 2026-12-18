import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../../app/di.dart';
import '../../../../app/theme.dart';
import '../../../../shared/ui_state.dart';
import '../../../../shared/widgets/authorized_photo.dart';
import '../../../../shared/widgets/error_retry.dart';
import '../../../../shared/widgets/glass_surface.dart';
import '../../../../shared/widgets/loaded_at_bar.dart';
import '../../../../shared/widgets/size_list.dart';
import '../../../auth/controllers/session_controller.dart';
import '../../controllers/product_detail_controller.dart';
import '../../entities/product_detail.dart';
import '../widgets/stock_labels.dart';

/// Detail stok: one colour at a time, one row per size.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.session,
    required this.productId,
    this.highlightedVariantId,
  });

  final SessionController session;
  final String productId;
  final String? highlightedVariantId;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final ProductDetailController _controller;
  late final void Function() _removeHook;

  @override
  void initState() {
    super.initState();
    _controller = getIt<ProductDetailController>(
      param1: widget.productId,
      param2: widget.highlightedVariantId,
    );
    _removeHook = widget.session.addSignOutHook(_controller.clear);
    _controller.load();
  }

  @override
  void dispose() {
    _removeHook();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: SignalBuilder(
          builder: (context) => Text(switch (_controller.state.value) {
            UiSuccess<ProductDetail>(:final data) => data.name,
            _ => 'Detail stok',
          }),
        ),
      ),
      body: SafeArea(
        child: SignalBuilder(
          builder: (context) => switch (_controller.state.value) {
            UiInitial() ||
            UiLoading() => const Center(child: CircularProgressIndicator()),
            UiFailure(:final failure) => ErrorRetry(
              message: failure.message,
              onRetry: _controller.load,
            ),
            UiSuccess(:final data) => _Content(
              detail: data,
              controller: _controller,
            ),
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.detail, required this.controller});

  final ProductDetail detail;
  final ProductDetailController controller;

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(builder: (context) => _body(context));
  }

  Widget _body(BuildContext context) {
    final colors = controller.colors.value;
    final selected = controller.selectedColor.value;
    final variants = controller.selectedVariants.value;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          LoadedAtBar(
            loadedAt: controller.loadedAt.value,
            onRefresh: controller.refresh,
          ),
          if (variants.isEmpty)
            const GlassSurface(
              padding: EdgeInsets.all(24),
              child: Text(
                'Produk ini belum punya varian',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            )
          else ...[
            Center(
              child: AuthorizedPhoto(
                key: ValueKey(controller.selectedPhotoUrl.value),
                path: controller.selectedPhotoUrl.value,
                size: 200,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in colors)
                  ChoiceChip(
                    label: Text(colorLabel(color)),
                    selected: color == selected,
                    showCheckmark: true,
                    selectedColor: AppColors.control,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: color == selected
                          ? AppColors.white
                          : AppColors.ink,
                    ),
                    checkmarkColor: AppColors.white,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => controller.selectColor(color),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            GlassSurface(
              padding: const EdgeInsets.all(8),
              child: SizeList(
                rows: [
                  for (final v in variants)
                    SizeRowData(
                      id: v.id,
                      size: v.size.isEmpty ? '-' : v.size,
                      booth: v.booth,
                      warehouse: v.warehouse,
                    ),
                ],
                highlightedSizeId: controller.highlightedVariantId.value,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
