import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_config.dart';
import 'auth_interceptor.dart';
import 'session_expired_notifier.dart';

/// Builds the one [Dio] used for the whole API, photos included: the photo
/// endpoints need the bearer token too, so image loaders must use [dio] (or
/// copy its headers) rather than a client of their own.
class ApiClient {
  ApiClient({
    required ApiConfig config,
    required TokenStorage tokens,
    required this.sessionExpired,
    HttpClientAdapter? adapter,
  }) : dio = _build(config),
       _refreshDio = _build(config) {
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
      _refreshDio.httpClientAdapter = adapter;
    }
    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        refreshDio: _refreshDio,
        tokens: tokens,
        sessionExpired: sessionExpired,
      ),
    );
  }

  final Dio dio;
  final Dio _refreshDio;
  final SessionExpiredNotifier sessionExpired;

  static Dio _build(ApiConfig config) => Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      contentType: Headers.jsonContentType,
      headers: {'X-App-Client': 'mmmart-app'},
    ),
  );
}
