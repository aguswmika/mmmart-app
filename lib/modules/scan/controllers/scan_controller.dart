import 'package:signals/signals.dart';

import '../../../shared/failure.dart';
import '../../../shared/result.dart';
import '../../stock/entities/variant_ref.dart';
import '../../stock/repositories/stock_repository.dart';

/// Outcome of the latest scan or typed SKU.
sealed class ScanState {
  const ScanState();
}

/// Nothing pending; the camera keeps scanning and typed entry is available.
final class ScanIdle extends ScanState {
  const ScanIdle();
}

/// A lookup for [code] is in flight.
final class ScanLooking extends ScanState {
  const ScanLooking(this.code);

  final String code;
}

/// [ref] says which product to open and which size to mark.
final class ScanFound extends ScanState {
  const ScanFound(this.ref);

  final VariantRef ref;
}

/// The server does not know [code]; [message] is the server's own text. Call
/// [ScanController.reset] to continue scanning.
final class ScanNotFound extends ScanState {
  const ScanNotFound(this.code, this.message);

  final String code;
  final String message;
}

/// The lookup failed (network, server). [ScanController.retry] repeats it.
final class ScanFailed extends ScanState {
  const ScanFailed(this.code, this.failure);

  final String code;
  final Failure failure;
}

/// State of the scan screen. A QR label is taken as the bare SKU: the trimmed
/// text is used as the SKU, with no parsing. The same intent serves a scanned
/// value and a typed SKU.
class ScanController {
  ScanController(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Same code seen again inside this window is a camera re-reading one frame.
  static const duplicateWindow = Duration(seconds: 2);

  final StockRepository _repository;
  final DateTime Function() _now;

  final _state = signal<ScanState>(const ScanIdle());
  final _permissionDenied = signal<bool>(false);

  String? _lastCode;
  DateTime? _lastAt;
  int _generation = 0;
  bool _disposed = false;

  ReadonlySignal<ScanState> get state => _state;

  /// True when the camera is not allowed; the UI then offers typed entry.
  ReadonlySignal<bool> get permissionDenied => _permissionDenied;

  void setPermissionDenied(bool value) => _permissionDenied.value = value;

  /// Looks up [rawCode] (scanned or typed). Empty input, a lookup already in
  /// flight, an unfinished result and the same code within [duplicateWindow]
  /// are ignored.
  Future<void> submit(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty) return;
    if (_state.value is! ScanIdle) return;
    final at = _now();
    final lastAt = _lastAt;
    if (code == _lastCode &&
        lastAt != null &&
        at.difference(lastAt) < duplicateWindow) {
      return;
    }
    await _lookup(code);
  }

  /// Repeats the failed lookup; no effect unless the state is [ScanFailed].
  Future<void> retry() async {
    final current = _state.value;
    if (current is! ScanFailed) return;
    await _lookup(current.code);
  }

  /// Returns to [ScanIdle] after a not-found or failed result so scanning
  /// continues. Does not cancel a lookup in flight.
  void reset() {
    if (_state.value is ScanLooking) return;
    _state.value = const ScanIdle();
  }

  /// Back to idle for a new visit (e.g. after returning from a product);
  /// ignores any answer still in flight and forgets the last code.
  void clear() {
    _generation++;
    _lastCode = null;
    _lastAt = null;
    _state.value = const ScanIdle();
  }

  Future<void> _lookup(String code) async {
    final generation = ++_generation;
    _lastCode = code;
    _lastAt = _now();
    _state.value = ScanLooking(code);
    final result = await _repository.findBySku(code);
    if (_disposed || generation != _generation) return;
    _lastAt = _now();
    _state.value = switch (result) {
      Ok(:final value) => ScanFound(value),
      Err(:final failure) when failure is NotFoundFailure => ScanNotFound(
        code,
        failure.message,
      ),
      Err(:final failure) => ScanFailed(code, failure),
    };
  }

  void dispose() {
    _disposed = true;
    _state.dispose();
    _permissionDenied.dispose();
  }
}
