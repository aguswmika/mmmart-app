import 'package:mmmart_app/modules/stock/entities/product_detail.dart';
import 'package:mmmart_app/modules/stock/entities/product_summary.dart';
import 'package:mmmart_app/modules/stock/entities/variant_ref.dart';
import 'package:mmmart_app/modules/stock/repositories/stock_repository.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/result.dart';

/// Hand-written [StockRepository] whose answers each test scripts. An unscripted
/// call answers `Err(UnknownFailure)` so a missing script is visible.
class ScriptedStockRepository implements StockRepository {
  Future<Result<List<ProductSummary>>> Function()? onList;
  Future<Result<ProductDetail>> Function(String id)? onGet;
  Future<Result<VariantRef>> Function(String sku)? onSku;

  int listCalls = 0;
  final getIds = <String>[];

  @override
  Future<Result<List<ProductSummary>>> listProducts() {
    listCalls++;
    final script = onList;
    if (script == null) {
      return Future.value(Err<List<ProductSummary>>(const UnknownFailure()));
    }
    return script();
  }

  @override
  Future<Result<ProductDetail>> getProduct(String id) {
    getIds.add(id);
    final script = onGet;
    if (script == null) {
      return Future.value(Err<ProductDetail>(const UnknownFailure()));
    }
    return script(id);
  }

  @override
  Future<Result<VariantRef>> findBySku(String sku) {
    final script = onSku;
    if (script == null) {
      return Future.value(Err<VariantRef>(const UnknownFailure()));
    }
    return script(sku);
  }
}
