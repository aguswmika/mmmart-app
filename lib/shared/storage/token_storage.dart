import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the session tokens live. Implementations must never log token values.
abstract interface class TokenStorage {
  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  /// When the access token expires (UTC), or null when unknown.
  Future<DateTime?> readExpiresAt();

  /// Replaces the stored pair. The refresh token is rotated on every refresh,
  /// so both tokens are always saved together.
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    DateTime? expiresAt,
  });

  /// Removes everything. Must work without a network.
  Future<void> clear();
}

/// Tokens in the platform keychain / keystore.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'auth.access_token';
  static const _refreshKey = 'auth.refresh_token';
  static const _expiresKey = 'auth.expires_at';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);

  @override
  Future<DateTime?> readExpiresAt() async {
    final raw = await _storage.read(key: _expiresKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    DateTime? expiresAt,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
    if (expiresAt == null) {
      await _storage.delete(key: _expiresKey);
    } else {
      await _storage.write(
        key: _expiresKey,
        value: expiresAt.toUtc().toIso8601String(),
      );
    }
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _expiresKey);
  }
}

/// Keeps tokens in memory only. For tests and fakes.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage({
    String? accessToken,
    String? refreshToken,
    DateTime? expiresAt,
  }) {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _expiresAt = expiresAt;
  }

  String? _accessToken;
  String? _refreshToken;
  DateTime? _expiresAt;

  @override
  Future<String?> readAccessToken() async => _accessToken;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<DateTime?> readExpiresAt() async => _expiresAt;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    DateTime? expiresAt,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _expiresAt = expiresAt;
  }

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    _expiresAt = null;
  }
}
