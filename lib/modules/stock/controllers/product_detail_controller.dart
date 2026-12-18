import 'package:signals/signals.dart';

import '../../../shared/result.dart';
import '../../../shared/ui_state.dart';
import '../entities/product_detail.dart';
import '../entities/variant.dart';
import '../repositories/stock_repository.dart';

/// State of one product's screen: sizes of one colour at a time.
///
/// Pass [highlightedVariantId] when opened from a scan: its colour is selected
/// on load and its size is marked.
class ProductDetailController {
  ProductDetailController(
    this._repository,
    this.productId, {
    String? highlightedVariantId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _highlightedVariantId = signal(highlightedVariantId) {
    _colors = computed(
      () => switch (_state.value) {
        UiSuccess<ProductDetail>(:final data) => data.colors,
        _ => const <String>[],
      },
    );
    _selectedVariants = computed(() {
      final state = _state.value;
      final color = _selectedColor.value;
      if (state is! UiSuccess<ProductDetail> || color == null) {
        return const <Variant>[];
      }
      return state.data.variantsOf(color);
    });
    _selectedPhotoUrl = computed(() {
      for (final v in _selectedVariants.value) {
        if (v.photoUrl != null) return v.photoUrl;
      }
      return null;
    });
  }

  final StockRepository _repository;
  final String productId;
  final DateTime Function() _now;

  final _state = signal<UiState<ProductDetail>>(const UiInitial());
  final _selectedColor = signal<String?>(null);
  final Signal<String?> _highlightedVariantId;
  final _loadedAt = signal<DateTime?>(null);
  late final Computed<List<String>> _colors;
  late final Computed<List<Variant>> _selectedVariants;
  late final Computed<String?> _selectedPhotoUrl;

  int _generation = 0;
  bool _disposed = false;

  ReadonlySignal<UiState<ProductDetail>> get state => _state;

  /// Colours in the server's order; may contain `''` (no colour, the UI picks
  /// the label). Empty unless the state is success.
  ReadonlySignal<List<String>> get colors => _colors;

  /// The chosen colour; null until loaded.
  ReadonlySignal<String?> get selectedColor => _selectedColor;

  /// Variants of [selectedColor] in the server's order, one row per size.
  ReadonlySignal<List<Variant>> get selectedVariants => _selectedVariants;

  /// Server path of the first photo of the selected colour, or null.
  ReadonlySignal<String?> get selectedPhotoUrl => _selectedPhotoUrl;

  /// Variant to mark (from a scan), or null.
  ReadonlySignal<String?> get highlightedVariantId => _highlightedVariantId;

  /// When the data on screen was loaded; null before the first success.
  ReadonlySignal<DateTime?> get loadedAt => _loadedAt;

  void selectColor(String color) {
    final state = _state.value;
    if (state is UiSuccess<ProductDetail> &&
        state.data.colors.contains(color)) {
      _selectedColor.value = color;
    }
  }

  Future<void> load() => _fetch(showLoading: true);

  /// Reload. Data on screen stays until the answer arrives; a failed reload
  /// replaces it with a failure state.
  Future<void> refresh() =>
      _fetch(showLoading: _state.value is! UiSuccess<ProductDetail>);

  /// Drops loaded data (sign-out) and ignores any answer still in flight.
  void clear() {
    _generation++;
    _state.value = const UiInitial();
    _selectedColor.value = null;
    _highlightedVariantId.value = null;
    _loadedAt.value = null;
  }

  Future<void> _fetch({required bool showLoading}) async {
    final generation = ++_generation;
    if (showLoading) _state.value = const UiLoading();
    final result = await _repository.getProduct(productId);
    if (_disposed || generation != _generation) return;
    switch (result) {
      case Ok(:final value):
        batch(() {
          _selectedColor.value = _chooseColor(value);
          _state.value = UiSuccess(value);
          _loadedAt.value = _now();
        });
      case Err(:final failure):
        batch(() {
          _state.value = UiFailure(failure);
          _selectedColor.value = null;
          _loadedAt.value = null;
        });
    }
  }

  /// Highlighted variant's colour first, then the colour already chosen if it
  /// still exists, else the first colour.
  String? _chooseColor(ProductDetail detail) {
    final id = _highlightedVariantId.value;
    if (id != null) {
      final highlighted = detail.variantById(id);
      if (highlighted != null) return highlighted.color;
    }
    final colors = detail.colors;
    final current = _selectedColor.value;
    if (current != null && colors.contains(current)) return current;
    return colors.isEmpty ? null : colors.first;
  }

  void dispose() {
    _disposed = true;
    _colors.dispose();
    _selectedVariants.dispose();
    _selectedPhotoUrl.dispose();
    _state.dispose();
    _selectedColor.dispose();
    _highlightedVariantId.dispose();
    _loadedAt.dispose();
  }
}
