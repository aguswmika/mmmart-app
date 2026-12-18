import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_config.dart';
import 'api_envelope.dart';
import 'session_expired_notifier.dart';

/// Adds the bearer token and renews it on 401.
///
/// - Login, refresh and logout carry no token and are never retried.
/// - On 401 the token is refreshed once. Requests that fail while a refresh
///   runs wait for it (one refresh call in total) and are retried with the new
///   token.
/// - The refresh token is rotated, so the new pair is stored each time.
/// - When the server refuses the refresh, the tokens are cleared and
///   [SessionExpiredNotifier] fires. A network error during refresh keeps the
///   tokens (the user may only be offline).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.tokens,
    required this.sessionExpired,
  });

  /// The client being intercepted; used to retry requests.
  final Dio dio;

  /// A client without this interceptor, used for the refresh call only.
  final Dio refreshDio;
  final TokenStorage tokens;
  final SessionExpiredNotifier sessionExpired;

  static const _retriedKey = 'auth.retried';
  static const _sentTokenKey = 'auth.sentToken';
  static const _publicPaths = [
    ApiPaths.login,
    ApiPaths.refresh,
    ApiPaths.logout,
  ];

  Future<String>? _refreshing;

  static bool _isPublic(String path) =>
      _publicPaths.any((p) => path == p || path.endsWith(p));

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublic(options.path)) {
      final token = await tokens.readAccessToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
        options.extra[_sentTokenKey] = token;
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        _isPublic(request.path) ||
        request.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    final String token;
    try {
      final sent = request.extra[_sentTokenKey] as String?;
      final current = await tokens.readAccessToken();
      // Another request already renewed the token since this one was sent.
      token = (current != null && current != sent)
          ? current
          : await _refreshOnce();
    } on _SessionEnded {
      return handler.next(err);
    } on DioException catch (e) {
      return handler.next(e);
    }

    try {
      final retry = request.copyWith(
        headers: {...request.headers, 'Authorization': 'Bearer $token'},
        extra: {...request.extra, _retriedKey: true, _sentTokenKey: token},
      );
      handler.resolve(await dio.fetch<dynamic>(retry));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<String> _refreshOnce() {
    final running = _refreshing;
    if (running != null) return running;
    final future = _refresh();
    _refreshing = future;
    return future.whenComplete(() => _refreshing = null);
  }

  Future<String> _refresh() async {
    final refreshToken = await tokens.readRefreshToken();
    if (refreshToken == null) {
      await _endSession();
      throw const _SessionEnded();
    }
    try {
      final response = await refreshDio.post<dynamic>(
        ApiPaths.refresh,
        data: {'refresh_token': refreshToken},
      );
      final envelope = ApiEnvelope.fromJson(response.data);
      final data = envelope.data;
      if (envelope.isError || data is! Map) {
        throw const FormatException('Jawaban refresh tidak valid.');
      }
      final access = data['access_token'];
      final refresh = data['refresh_token'];
      if (access is! String || refresh is! String) {
        throw const FormatException('Jawaban refresh tidak valid.');
      }
      final expires = data['expires_at'];
      await tokens.saveTokens(
        accessToken: access,
        refreshToken: refresh,
        expiresAt: expires is String ? DateTime.tryParse(expires) : null,
      );
      return access;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        await _endSession();
        throw const _SessionEnded();
      }
      rethrow;
    } on FormatException {
      await _endSession();
      throw const _SessionEnded();
    }
  }

  Future<void> _endSession() async {
    await tokens.clear();
    sessionExpired.notify();
  }
}

class _SessionEnded implements Exception {
  const _SessionEnded();
}
