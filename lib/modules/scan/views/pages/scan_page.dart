import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../../app/di.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_retry.dart';
import '../../controllers/scan_controller.dart';
import '../widgets/camera_scanner.dart';

/// Scan: camera preview for QR labels, plus an always visible SKU field.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key, this.scannerBuilder});

  /// Replaces the camera area; null uses the real camera.
  final ScannerBuilder? scannerBuilder;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  /// How long a "not found" message stays before scanning continues.
  static const _messageDuration = Duration(seconds: 4);

  late final ScanController _controller;
  late final void Function() _stopEffect;
  final _skuField = TextEditingController();
  Timer? _resetTimer;
  bool _away = false;

  @override
  void initState() {
    super.initState();
    _controller = getIt<ScanController>();
    _stopEffect = effect(() {
      final state = _controller.state.value;
      if (state is ScanFound) {
        _open(state);
      } else if (state is ScanNotFound) {
        _resetTimer?.cancel();
        _resetTimer = Timer(_messageDuration, _controller.reset);
      }
    });
  }

  Future<void> _open(ScanFound found) async {
    // Leave the camera off while the product is on top of this page.
    setState(() => _away = true);
    await context.push(
      '/products/${found.ref.productId}?variant=${found.ref.variantId}',
    );
    if (!mounted) return;
    _controller.clear();
    _skuField.clear();
    setState(() => _away = false);
  }

  void _submitTyped() {
    FocusScope.of(context).unfocus();
    // A pending message or failure must not block a new typed SKU.
    _controller.reset();
    _controller.submit(_skuField.text);
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _stopEffect();
    _skuField.dispose();
    _controller.dispose();
    super.dispose();
  }

  Widget _camera(BuildContext context) {
    final builder = widget.scannerBuilder;
    if (builder != null) {
      return builder(
        context,
        _controller.submit,
        () => _controller.setPermissionDenied(true),
      );
    }
    return CameraScanner(
      onCode: _controller.submit,
      onPermissionDenied: () => _controller.setPermissionDenied(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan')),
      body: SafeArea(
        child: SignalBuilder(
          builder: (context) {
            final denied = _controller.permissionDenied.value;
            final entry = _SkuEntry(
              field: _skuField,
              onSubmit: _submitTyped,
              busy: _controller.state.value is ScanLooking,
            );
            final result = _ResultArea(controller: _controller);
            if (denied) {
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const _PermissionNotice(),
                  const SizedBox(height: 20),
                  entry,
                  const SizedBox(height: 16),
                  result,
                ],
              );
            }
            return Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: ColoredBox(
                        color: AppColors.ink,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (!_away) _camera(context),
                            const _Hint(),
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 12,
                              child: result,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: entry,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Arahkan kamera ke label QR produk',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _PermissionNotice extends StatelessWidget {
  const _PermissionNotice();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.no_photography_outlined, size: 40, color: AppColors.muted),
        SizedBox(height: 12),
        Text(
          'Kamera tidak diizinkan',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 8),
        Text(
          'Izinkan akses kamera di pengaturan ponsel untuk memindai label QR. '
          'Sementara itu, ketik SKU produk di bawah.',
          style: TextStyle(fontSize: 16, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _SkuEntry extends StatelessWidget {
  const _SkuEntry({
    required this.field,
    required this.onSubmit,
    required this.busy,
  });

  final TextEditingController field;
  final VoidCallback onSubmit;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: field,
            textInputAction: TextInputAction.search,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            decoration: const InputDecoration(
              hintText: 'Ketik SKU',
              prefixIcon: Icon(Icons.qr_code_2),
            ),
            onSubmitted: (_) => onSubmit(),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 56,
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 56)),
            onPressed: busy ? null : onSubmit,
            child: const Text('Cari'),
          ),
        ),
      ],
    );
  }
}

/// Lookup progress, "not found" banner and failure with retry.
class _ResultArea extends StatelessWidget {
  const _ResultArea({required this.controller});

  final ScanController controller;

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (context) => switch (controller.state.value) {
        ScanIdle() || ScanFound() => const SizedBox.shrink(),
        ScanLooking() => const _Card(
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Mencari produk...', style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
        ScanNotFound(:final message) => _Card(
          child: Row(
            children: [
              const Icon(Icons.search_off, color: AppColors.emptyInk),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: controller.reset,
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
        ScanFailed(:final failure) => _Card(
          child: SizedBox(
            height: 220,
            child: ErrorRetry(
              message: failure.message,
              onRetry: controller.retry,
            ),
          ),
        ),
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}
