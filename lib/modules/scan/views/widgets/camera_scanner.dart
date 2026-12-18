import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';

/// Builds the camera area. Tests pass a fake that emits codes without a camera.
typedef ScannerBuilder = Widget Function(
  BuildContext context,
  void Function(String code) onCode,
  VoidCallback onPermissionDenied,
);

/// The real camera preview: QR codes only. It owns and disposes its controller,
/// which stops the camera.
class CameraScanner extends StatefulWidget {
  const CameraScanner({
    super.key,
    required this.onCode,
    required this.onPermissionDenied,
  });

  final void Function(String code) onCode;
  final VoidCallback onPermissionDenied;

  @override
  State<CameraScanner> createState() => _CameraScannerState();
}

class _CameraScannerState extends State<CameraScanner> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        widget.onCode(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: _onDetect,
      errorBuilder: (context, error) {
        if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onPermissionDenied();
          });
          return const SizedBox.shrink();
        }
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Kamera tidak bisa dipakai. Ketik SKU di bawah.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.white, fontSize: 16),
            ),
          ),
        );
      },
    );
  }
}
