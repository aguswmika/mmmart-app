import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../../app/di.dart';
import '../../../../app/theme.dart';
import '../../../../shared/ui_state.dart';
import '../../../../shared/widgets/authorized_photo.dart';
import '../../../../shared/widgets/error_retry.dart';
import '../../../../shared/widgets/glass_surface.dart';
import '../../../../shared/widgets/loaded_at_bar.dart';
import '../../../../shared/widgets/tappable_card.dart';
import '../../../auth/controllers/session_controller.dart';
import '../../controllers/product_list_controller.dart';
import '../../entities/product_summary.dart';

/// Stok: all products with totals, searchable by name.
class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key, required this.session});

  final SessionController session;

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  late final ProductListController _controller;
  late final void Function() _removeHook;
  final _searchField = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = getIt<ProductListController>();
    _removeHook = widget.session.addSignOutHook(() {
      _controller.clear();
      _searchField.clear();
    });
    _controller.load();
  }

  @override
  void dispose() {
    _removeHook();
    _searchField.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Text(
                'Stok',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchField,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Cari nama produk',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: _controller.setQuery,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SignalBuilder(
                builder: (context) => LoadedAtBar(
                  loadedAt: _controller.loadedAt.value,
                  onRefresh: _controller.refresh,
                ),
              ),
            ),
            Expanded(
              child: SignalBuilder(
                builder: (context) => switch (_controller.state.value) {
                  UiInitial() || UiLoading() => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  UiFailure(:final failure) => ErrorRetry(
                    message: failure.message,
                    onRetry: _controller.load,
                  ),
                  UiSuccess() => _ProductList(
                    products: _controller.filtered.value,
                    searching: _controller.query.value.trim().isNotEmpty,
                    onRefresh: _controller.refresh,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList({
    required this.products,
    required this.searching,
    required this.onRefresh,
  });

  final List<ProductSummary> products;
  final bool searching;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 16;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: products.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottom),
              children: [
                GlassSurface(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    searching ? 'Produk tidak ditemukan' : 'Belum ada produk',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, 8, 20, bottom),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) =>
                  _ProductRow(product: products[index]),
            ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.product});

  final ProductSummary product;

  @override
  Widget build(BuildContext context) {
    return TappableCard(
      onTap: () => context.push('/products/${product.id}'),
      child: Row(
        children: [
          AuthorizedPhoto(path: product.thumbUrl, size: 64),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 16,
                  children: [
                    Text(
                      'Booth ${product.booth}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Gudang ${product.warehouse}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}
