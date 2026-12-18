import 'package:flutter/foundation.dart';

/// Base URL of the API, set at build time with `--dart-define=API_URL=...`.
///
/// Release builds accept HTTPS only; cleartext is allowed in debug so a local
/// server can be used.
class ApiConfig {
  ApiConfig(String baseUrl, {bool isRelease = kReleaseMode})
    : baseUrl = _validate(baseUrl, isRelease);

  /// Reads `API_URL` from the build.
  factory ApiConfig.fromEnvironment() =>
      ApiConfig(const String.fromEnvironment('API_URL'));

  /// Without a trailing slash.
  final String baseUrl;

  static String _validate(String raw, bool isRelease) {
    final url = raw.trim();
    if (url.isEmpty) {
      throw StateError(
        'API_URL belum diatur. Jalankan dengan --dart-define=API_URL=https://...',
      );
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
      throw StateError('API_URL tidak valid.');
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') {
      throw StateError('API_URL harus memakai http atau https.');
    }
    if (isRelease && scheme != 'https') {
      throw StateError('Build rilis hanya menerima API_URL dengan https.');
    }
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
}

/// Paths of the mobile API (contract: mobile-api.md).
abstract final class ApiPaths {
  static const prefix = '/api/v1';
  static const login = '$prefix/auth/login';
  static const refresh = '$prefix/auth/refresh';
  static const logout = '$prefix/auth/logout';
  static const me = '$prefix/auth/me';
  static const products = '$prefix/products';
  static String product(String id) => '$prefix/products/$id';
  static String variantBySku(String sku) =>
      '$prefix/variants/by-sku/${Uri.encodeComponent(sku)}';
}
