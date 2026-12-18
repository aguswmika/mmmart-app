import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../modules/auth/controllers/login_controller.dart';
import '../modules/auth/controllers/session_controller.dart';
import '../modules/auth/repositories/auth_repository.dart';
import '../modules/scan/controllers/scan_controller.dart';
import '../modules/stock/controllers/home_controller.dart';
import '../modules/stock/controllers/product_detail_controller.dart';
import '../modules/stock/controllers/product_list_controller.dart';
import '../modules/stock/repositories/photo_url_resolver.dart';
import '../modules/stock/repositories/stock_repository.dart';
import '../modules/stock/repositories/stock_repository_impl.dart';
import '../shared/network/api_client.dart';
import '../shared/network/api_config.dart';
import '../shared/network/session_expired_notifier.dart';
import '../shared/storage/token_storage.dart';

final getIt = GetIt.instance;

/// Registers repositories (lazy singletons) and controllers (factories).
void setupDi() {
  getIt
    ..registerLazySingleton<TokenStorage>(SecureTokenStorage.new)
    ..registerLazySingleton<SessionExpiredNotifier>(SessionExpiredNotifier.new)
    ..registerLazySingleton<ApiClient>(
      () => ApiClient(
        config: ApiConfig.fromEnvironment(),
        tokens: getIt<TokenStorage>(),
        sessionExpired: getIt<SessionExpiredNotifier>(),
      ),
    )
    ..registerLazySingleton<Dio>(() => getIt<ApiClient>().dio)
    ..registerLazySingleton<AuthRepository>(
      () =>
          AuthRepositoryImpl(dio: getIt<Dio>(), tokens: getIt<TokenStorage>()),
    )
    ..registerLazySingleton<SessionController>(
      () => SessionController(
        repository: getIt<AuthRepository>(),
        sessionExpired: getIt<SessionExpiredNotifier>(),
      ),
    )
    ..registerFactory<LoginController>(
      () => LoginController(
        repository: getIt<AuthRepository>(),
        session: getIt<SessionController>(),
      ),
    )
    ..registerLazySingleton<StockRepository>(
      () => StockRepositoryImpl(getIt<Dio>()),
    )
    ..registerLazySingleton<PhotoUrlResolver>(
      () => PhotoUrlResolver(getIt<Dio>().options.baseUrl),
    )
    ..registerFactory<HomeController>(
      () => HomeController(getIt<StockRepository>()),
    )
    ..registerFactory<ProductListController>(
      () => ProductListController(getIt<StockRepository>()),
    )
    ..registerFactory<ScanController>(
      () => ScanController(getIt<StockRepository>()),
    )
    ..registerFactoryParam<ProductDetailController, String, String?>(
      (productId, highlightedVariantId) => ProductDetailController(
        getIt<StockRepository>(),
        productId,
        highlightedVariantId: highlightedVariantId,
      ),
    );
}
