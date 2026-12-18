import 'package:signals/signals.dart';

import '../../../shared/failure.dart';
import '../../../shared/result.dart';
import '../../../shared/ui_state.dart';
import '../entities/product_detail.dart';
import '../entities/product_summary.dart';
import '../entities/restock_item.dart';
import '../repositories/stock_repository.dart';

/// State of the home screen: variants that are empty or low at the booth.
///
/// The API has no restock endpoint and a product total can hide an empty size,
/// so a load fetches the product list and then every product's detail in
/// parallel, and keeps variants with `booth <= RestockItem.lowThreshold`. If
/// any request fails the whole load is a failure; a partial list would hide
/// missing items.
class HomeController {
  HomeController(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _outCount = computed(() => _items.where((i) => i.isOut).length);
    _lowCount = computed(() => _items.where((i) => !i.isOut).length);
  }

  final StockRepository _repository;
  final DateTime Function() _now;

  final _state = signal<UiState<List<RestockItem>>>(const UiInitial());
  final _loadedAt = signal<DateTime?>(null);
  late final Computed<int> _outCount;
  late final Computed<int> _lowCount;

  int _generation = 0;
  bool _disposed = false;

  Iterable<RestockItem> get _items => switch (_state.value) {
    UiSuccess<List<RestockItem>>(:final data) => data,
    _ => const <RestockItem>[],
  };

  /// Success holds the list ordered "Habis" (booth 0) first, then "Menipis"
  /// by lowest booth; an empty list means nothing to restock.
  ReadonlySignal<UiState<List<RestockItem>>> get state => _state;

  /// When the data on screen was loaded; null before the first success.
  ReadonlySignal<DateTime?> get loadedAt => _loadedAt;

  /// Number of variants with nothing left at the booth.
  ReadonlySignal<int> get outCount => _outCount;

  /// Number of variants low but not empty.
  ReadonlySignal<int> get lowCount => _lowCount;

  Future<void> load() => _fetch(showLoading: true);

  /// Reload. A list on screen stays until the answer arrives; a failed reload
  /// replaces it with a failure state.
  Future<void> refresh() =>
      _fetch(showLoading: _state.value is! UiSuccess<List<RestockItem>>);

  /// Drops loaded data (sign-out) and ignores any answer still in flight.
  void clear() {
    _generation++;
    _state.value = const UiInitial();
    _loadedAt.value = null;
  }

  Future<void> _fetch({required bool showLoading}) async {
    final generation = ++_generation;
    if (showLoading) _state.value = const UiLoading();
    final outcome = await _loadItems();
    if (_disposed || generation != _generation) return;
    switch (outcome) {
      case Ok(:final value):
        _state.value = UiSuccess(value);
        _loadedAt.value = _now();
      case Err(:final failure):
        _state.value = UiFailure(failure);
        _loadedAt.value = null;
    }
  }

  Future<Result<List<RestockItem>>> _loadItems() async {
    final list = await _repository.listProducts();
    final List<ProductSummary> products;
    switch (list) {
      case Ok(:final value):
        products = value;
      case Err(:final failure):
        return Err(failure);
    }

    final details = await Future.wait([
      for (final p in products) _repository.getProduct(p.id),
    ]);

    final items = <RestockItem>[];
    Failure? firstFailure;
    for (final result in details) {
      switch (result) {
        case Ok<ProductDetail>(:final value):
          for (final v in value.variants) {
            if (v.booth <= RestockItem.lowThreshold) {
              items.add(
                RestockItem(
                  productId: value.id,
                  productName: value.name,
                  variant: v,
                ),
              );
            }
          }
        case Err<ProductDetail>(:final failure):
          firstFailure ??= failure;
      }
    }
    if (firstFailure != null) return Err(firstFailure);

    // List.sort is not stable: the index keeps the server's order on ties.
    final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])]
      ..sort((a, b) {
        final byBooth = a.$2.variant.booth.compareTo(b.$2.variant.booth);
        return byBooth != 0 ? byBooth : a.$1.compareTo(b.$1);
      });
    return Ok([for (final e in indexed) e.$2]);
  }

  void dispose() {
    _disposed = true;
    _outCount.dispose();
    _lowCount.dispose();
    _state.dispose();
    _loadedAt.dispose();
  }
}
