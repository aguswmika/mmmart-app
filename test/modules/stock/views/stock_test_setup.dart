import 'package:get_it/get_it.dart';
import 'package:mmmart_app/modules/stock/controllers/home_controller.dart';
import 'package:mmmart_app/modules/stock/controllers/product_detail_controller.dart';
import 'package:mmmart_app/modules/stock/controllers/product_list_controller.dart';
import 'package:mmmart_app/modules/stock/repositories/fake_stock_repository.dart';
import 'package:mmmart_app/modules/stock/repositories/photo_url_resolver.dart';
import 'package:mmmart_app/modules/stock/repositories/stock_repository.dart';
import 'package:mmmart_app/shared/storage/token_storage.dart';

/// Registers the stock controllers on [getIt] over [repository]. Also
/// registers the token storage and photo resolver the photo widget needs
/// (TokenStorage only if not yet registered).
void registerStockDi(GetIt getIt, FakeStockRepository repository) {
  if (!getIt.isRegistered<TokenStorage>()) {
    getIt.registerSingleton<TokenStorage>(InMemoryTokenStorage());
  }
  getIt
    ..registerSingleton<StockRepository>(repository)
    ..registerSingleton<PhotoUrlResolver>(
      const PhotoUrlResolver('http://test.local'),
    )
    ..registerFactory<HomeController>(() => HomeController(repository))
    ..registerFactory<ProductListController>(
      () => ProductListController(repository),
    )
    ..registerFactoryParam<ProductDetailController, String, String?>(
      (id, variant) => ProductDetailController(
        repository,
        id,
        highlightedVariantId: variant,
      ),
    );
}
