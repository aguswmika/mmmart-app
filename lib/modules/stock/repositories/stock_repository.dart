import '../../../shared/result.dart';
import '../entities/product_detail.dart';
import '../entities/product_summary.dart';
import '../entities/variant_ref.dart';

/// Read-only access to the tenant's stock. Never throws; failures come back as
/// [Err].
abstract interface class StockRepository {
  /// All products of the tenant with totals, ordered by name.
  Future<Result<List<ProductSummary>>> listProducts();

  /// One product with its variants in the server's order.
  Future<Result<ProductDetail>> getProduct(String id);

  /// Resolves a scanned or typed SKU. Unknown SKU gives a `NotFoundFailure`
  /// with the server's message.
  Future<Result<VariantRef>> findBySku(String sku);
}
