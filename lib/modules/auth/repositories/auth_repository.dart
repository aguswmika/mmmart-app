import 'package:dio/dio.dart';

import '../../../shared/failure.dart';
import '../../../shared/network/api_config.dart';
import '../../../shared/network/api_envelope.dart';
import '../../../shared/network/failure_mapper.dart';
import '../../../shared/result.dart';
import '../../../shared/storage/token_storage.dart';
import '../entities/auth_user.dart';
import 'dtos/auth_user_dto.dart';
import 'dtos/login_response_dto.dart';

abstract interface class AuthRepository {
  /// Signs in and stores the tokens. A refusal carries the server's message.
  Future<Result<AuthUser>> login(String email, String password);

  /// The account of the stored session: `Ok(null)` when nobody is signed in,
  /// `Err(UnauthorizedFailure)` when the session cannot be renewed (tokens are
  /// then already cleared), another `Err` when the check could not be made
  /// (offline); tokens are kept in that case.
  Future<Result<AuthUser?>> restore();

  /// Revokes the refresh token on the server (best effort) and always clears
  /// the tokens on the device, even offline. Never throws.
  Future<void> logout();
}

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this._dio, required this._tokens});

  final Dio _dio;
  final TokenStorage _tokens;

  @override
  Future<Result<AuthUser>> login(String email, String password) async {
    try {
      final response = await _dio.post<Object?>(
        ApiPaths.login,
        data: {'email': email.trim(), 'password': password},
      );
      final envelope = ApiEnvelope.fromJson(response.data);
      if (envelope.isError) return Err(mapEnvelopeError(envelope));
      final dto = LoginResponseDto.fromJson(envelope.data);
      await _tokens.saveTokens(
        accessToken: dto.accessToken,
        refreshToken: dto.refreshToken,
        expiresAt: dto.expiresAt,
      );
      return Ok(dto.toEntity());
    } catch (e) {
      return Err(mapError(e));
    }
  }

  @override
  Future<Result<AuthUser?>> restore() async {
    try {
      final access = await _tokens.readAccessToken();
      final refresh = await _tokens.readRefreshToken();
      if (access == null && refresh == null) return const Ok(null);
      final response = await _dio.get<Object?>(ApiPaths.me);
      final envelope = ApiEnvelope.fromJson(response.data);
      if (envelope.isError) return Err(mapEnvelopeError(envelope));
      return Ok(AuthUserDto.fromJson(envelope.data).toEntity());
    } catch (e) {
      return Err(mapError(e));
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refresh = await _tokens.readRefreshToken();
      if (refresh != null) {
        await _dio.post<Object?>(
          ApiPaths.logout,
          data: {'refresh_token': refresh},
          options: Options(
            sendTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
          ),
        );
      }
    } catch (_) {
      // Best effort: the device is cleared below whatever happened.
    }
    try {
      await _tokens.clear();
    } catch (_) {
      // Nothing more can be done; never throw out of sign-out.
    }
  }
}

/// In-memory repository for screens and tests.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.password = 'rahasia123',
    this.wrongPasswordMessage = 'Email atau kata sandi salah',
    this.user = const AuthUser(
      id: 'fake-user',
      name: 'Made Supervisor',
      email: 'supervisor@kaossenja.test',
      role: 'tenant_supervisor',
      tenantName: 'Kaos Senja',
    ),
    this.restoreResult,
    this.delay = Duration.zero,
    this._signedIn,
  });

  /// The only password that signs in.
  final String password;
  final String wrongPasswordMessage;
  final AuthUser user;

  /// When set, [restore] returns it instead of the in-memory session.
  final Result<AuthUser?>? restoreResult;
  final Duration delay;

  AuthUser? _signedIn;
  int logoutCalls = 0;

  AuthUser? get signedInUser => _signedIn;

  @override
  Future<Result<AuthUser>> login(String email, String password) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (password != this.password) {
      return Err(UnauthorizedFailure(wrongPasswordMessage));
    }
    _signedIn = user;
    return Ok(user);
  }

  @override
  Future<Result<AuthUser?>> restore() async => restoreResult ?? Ok(_signedIn);

  @override
  Future<void> logout() async {
    logoutCalls++;
    _signedIn = null;
  }
}
