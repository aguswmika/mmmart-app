import 'package:signals/signals.dart';

import '../../../shared/result.dart';
import '../../../shared/ui_state.dart';
import '../entities/product_summary.dart';
import '../repositories/stock_repository.dart';

/// State of the product list screen: all products, searchable by name.
class ProductListController {
  ProductListController(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _filtered = computed(() {
      final state = _state.value;
      if (state is! UiSuccess<List<ProductSummary>>) {
        return const <ProductSummary>[];
      }
      final q = _query.value.trim().toLowerCase();
      if (q.isEmpty) return state.data;
      return [
        for (final p in state.data)
          if (p.name.toLowerCase().contains(q)) p,
      ];
    });
  }

  final StockRepository _repository;
  final DateTime Function() _now;

  final _state = signal<UiState<List<ProductSummary>>>(const UiInitial());
  final _query = signal('');
  final _loadedAt = signal<DateTime?>(null);
  late final Computed<List<ProductSummary>> _filtered;

  int _generation = 0;
  bool _disposed = false;

  ReadonlySignal<UiState<List<ProductSummary>>> get state => _state;

  /// Current search text.
  ReadonlySignal<String> get query => _query;

  /// Products whose name contains [query] (case ignored); all when empty.
  /// Empty unless the state is success.
  ReadonlySignal<List<ProductSummary>> get filtered => _filtered;

  /// When the data on screen was loaded; null before the first success.
  ReadonlySignal<DateTime?> get loadedAt => _loadedAt;

  void setQuery(String value) => _query.value = value;

  /// First load: shows loading, then success or failure.
  Future<void> load() => _fetch(showLoading: true);

  /// Reload. A list already on screen stays until the answer arrives; a
  /// failed reload replaces it with a failure state (never stale zeros).
  Future<void> refresh() =>
      _fetch(showLoading: _state.value is! UiSuccess<List<ProductSummary>>);

  /// Drops loaded data (sign-out) and ignores any answer still in flight.
  void clear() {
    _generation++;
    _state.value = const UiInitial();
    _loadedAt.value = null;
    _query.value = '';
  }

  Future<void> _fetch({required bool showLoading}) async {
    final generation = ++_generation;
    if (showLoading) _state.value = const UiLoading();
    final result = await _repository.listProducts();
    if (_disposed || generation != _generation) return;
    switch (result) {
      case Ok(:final value):
        _state.value = UiSuccess(value);
        _loadedAt.value = _now();
      case Err(:final failure):
        _state.value = UiFailure(failure);
        _loadedAt.value = null;
    }
  }

  void dispose() {
    _disposed = true;
    _filtered.dispose();
    _state.dispose();
    _query.dispose();
    _loadedAt.dispose();
  }
}
