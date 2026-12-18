import '../../entities/auth_user.dart';
import 'auth_user_dto.dart';

/// `data` of `POST /auth/login`.
class LoginResponseDto {
  const LoginResponseDto({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.user,
  });

  /// Throws [FormatException] when the payload is not a login answer.
  factory LoginResponseDto.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('Jawaban masuk tidak valid.');
    final access = json['access_token'];
    final refresh = json['refresh_token'];
    final expires = json['expires_at'];
    if (access is! String || refresh is! String) {
      throw const FormatException('Token tidak valid.');
    }
    return LoginResponseDto(
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expires is String ? DateTime.tryParse(expires)?.toUtc() : null,
      user: AuthUserDto.fromJson(json['user']),
    );
  }

  final String accessToken;
  final String refreshToken;
  final DateTime? expiresAt;
  final AuthUserDto user;

  AuthUser toEntity() => user.toEntity();
}
