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
import '../../../../shared/widgets/status_tag.dart';
import '../../../../shared/widgets/tappable_card.dart';
import '../../../auth/controllers/session_controller.dart';
import '../../controllers/home_controller.dart';
import '../../entities/restock_item.dart';
import '../widgets/stock_labels.dart';

/// Beranda: variants that are empty or low at the booth.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.session});

  final SessionController session;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeController _controller;
  late final void Function() _removeHook;

  @override
  void initState() {
    super.initState();
    _controller = getIt<HomeController>();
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
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(session: widget.session),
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
                  UiSuccess(:final data) => _RestockList(
                    items: data,
                    outCount: _controller.outCount.value,
                    lowCount: _controller.lowCount.value,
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

class _Header extends StatelessWidget {
  const _Header({required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SignalBuilder(
              builder: (context) {
                final state = session.state.value;
                if (state is! SessionSignedIn) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.user.tenantName,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    Text(
                      state.user.name,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          TextButton.icon(
            onPressed: session.signOut,
            icon: const Icon(Icons.logout, size: 20),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _RestockList extends StatelessWidget {
  const _RestockList({
    required this.items,
    required this.outCount,
    required this.lowCount,
    required this.onRefresh,
  });

  final List<RestockItem> items;
  final int outCount;
  final int lowCount;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 16;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, 24, 20, bottom),
              children: const [
                GlassSurface(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tidak ada yang perlu diisi ulang',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, 8, 20, bottom),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _Summary(outCount: outCount, lowCount: lowCount);
                }
                return _RestockRow(item: items[index - 1]);
              },
            ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.outCount, required this.lowCount});

  final int outCount;
  final int lowCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassSurface(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: _Count(
                    label: 'Habis',
                    value: outCount,
                    color: AppColors.alert,
                  ),
                ),
                Expanded(
                  child: _Count(
                    label: 'Menipis',
                    value: lowCount,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 20, left: 4),
            child: Text(
              'Perlu restok',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _RestockRow extends StatelessWidget {
  const _RestockRow({required this.item});

  final RestockItem item;

  @override
  Widget build(BuildContext context) {
    final v = item.variant;
    return TappableCard(
      onTap: () => context.push(
        Uri(
          path: '/products/${item.productId}',
          queryParameters: {'variant': v.id},
        ).toString(),
      ),
      child: Row(
        children: [
          AuthorizedPhoto(path: v.thumbUrl, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${variantLabel(v)} · Gudang ${v.warehouse}',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${v.booth}',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: v.booth <= 0 ? AppColors.alert : AppColors.ink,
                ),
              ),
              StatusTag(boothQty: v.booth),
            ],
          ),
        ],
      ),
    );
  }
}
