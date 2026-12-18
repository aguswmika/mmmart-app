import '../../../shared/failure.dart';
import '../../../shared/result.dart';
import '../entities/product_detail.dart';
import '../entities/product_summary.dart';
import '../entities/variant.dart';
import '../entities/variant_ref.dart';
import 'stock_repository.dart';

/// In-memory [StockRepository] with realistic data, for screens and tests.
///
/// Set [failure] (for example `const NetworkFailure()`) to make every call
/// fail, and [delay] to simulate latency.
class FakeStockRepository implements StockRepository {
  FakeStockRepository({
    List<ProductDetail>? products,
    this.failure,
    this.delay = Duration.zero,
  }) : products = products ?? sampleProducts();

  /// Detail of each product; summaries are derived from it.
  final List<ProductDetail> products;

  /// When not null, every call returns this failure.
  Failure? failure;

  Duration delay;

  /// Number of calls per method, for tests.
  int listCalls = 0;
  int getCalls = 0;
  int skuCalls = 0;

  static const sizes = ['XS', 'S', 'M', 'L', 'XL', '2XL', '3XL'];

  /// Product 1: seven sizes in two colours; Hitam/XS is out (0), Putih/M has 3.
  /// Product 2: one colour, no photo. Product 3: no colour and no size.
  static List<ProductDetail> sampleProducts() {
    const hitamPhoto = '/api/v1/photos/photo-hitam';
    const putihPhoto = '/api/v1/photos/photo-putih';
    Variant v(
      String id,
      String sku,
      String color,
      String size,
      int booth,
      int warehouse, {
      int price = 125000,
      String? photo,
    }) => Variant(
      id: id,
      sku: sku,
      color: color,
      size: size,
      price: price,
      booth: booth,
      warehouse: warehouse,
      photoUrl: photo,
      thumbUrl: photo == null ? null : '$photo/thumb',
    );

    final hitamBooth = [0, 8, 12, 10, 7, 6, 9];
    final putihBooth = [9, 11, 3, 14, 8, 10, 12];
    return [
      ProductDetail(
        id: 'prod-logo',
        name: 'Kaos Senja Logo',
        variants: [
          for (var i = 0; i < sizes.length; i++)
            v(
              'var-htm-${sizes[i].toLowerCase()}',
              'KS-HTM-${sizes[i]}',
              'Hitam',
              sizes[i],
              hitamBooth[i],
              20 - i,
              photo: hitamPhoto,
            ),
          for (var i = 0; i < sizes.length; i++)
            v(
              'var-pth-${sizes[i].toLowerCase()}',
              'KS-PTH-${sizes[i]}',
              'Putih',
              sizes[i],
              putihBooth[i],
              15 - i,
              price: 120000,
              photo: putihPhoto,
            ),
        ],
      ),
      ProductDetail(
        id: 'prod-tas',
        name: 'Tas Kanvas Senja',
        variants: [
          v('var-tas-s', 'TS-KRM-S', 'Krem', 'S', 4, 10, price: 85000),
          v('var-tas-m', 'TS-KRM-M', 'Krem', 'M', 18, 5, price: 95000),
        ],
      ),
      ProductDetail(
        id: 'prod-stiker',
        name: 'Stiker Senja',
        variants: [v('var-stk', 'ST-001', '', '', 40, 100, price: 5000)],
      ),
    ];
  }

  static ProductSummary summaryOf(ProductDetail p) {
    final colors = p.colors.where((c) => c.isNotEmpty).length;
    final sizeSet = {
      for (final v in p.variants)
        if (v.size.isNotEmpty) v.size,
    };
    final thumb = p.variants
        .map((v) => v.thumbUrl)
        .whereType<String>()
        .firstOrNull;
    return ProductSummary(
      id: p.id,
      name: p.name,
      colorCount: colors,
      sizeCount: sizeSet.length,
      booth: p.variants.fold(0, (sum, v) => sum + v.booth),
      warehouse: p.variants.fold(0, (sum, v) => sum + v.warehouse),
      thumbUrl: thumb,
    );
  }

  @override
  Future<Result<List<ProductSummary>>> listProducts() async {
    listCalls++;
    await _wait();
    final f = failure;
    if (f != null) return Err(f);
    final list = [for (final p in products) summaryOf(p)]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Ok(list);
  }

  @override
  Future<Result<ProductDetail>> getProduct(String id) async {
    getCalls++;
    await _wait();
    final f = failure;
    if (f != null) return Err(f);
    for (final p in products) {
      if (p.id == id) return Ok(p);
    }
    return const Err(NotFoundFailure('Produk tidak ditemukan'));
  }

  @override
  Future<Result<VariantRef>> findBySku(String sku) async {
    skuCalls++;
    await _wait();
    final f = failure;
    if (f != null) return Err(f);
    final wanted = sku.trim().toLowerCase();
    for (final p in products) {
      for (final v in p.variants) {
        if (v.sku.toLowerCase() == wanted) {
          return Ok(VariantRef(productId: p.id, variantId: v.id));
        }
      }
    }
    return const Err(NotFoundFailure('SKU tidak ditemukan'));
  }

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }
}
