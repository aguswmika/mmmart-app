import '../../entities/auth_user.dart';

/// `user` of the login answer and `data` of `GET /auth/me`.
class AuthUserDto {
  const AuthUserDto({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.tenantName,
  });

  /// Throws [FormatException] when a field is missing or not a string.
  factory AuthUserDto.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('Pengguna tidak valid.');
    String field(String key) {
      final value = json[key];
      if (value is! String) throw FormatException('Field $key tidak valid.');
      return value;
    }

    return AuthUserDto(
      id: field('id'),
      name: field('name'),
      email: field('email'),
      role: field('role'),
      tenantName: field('tenant_name'),
    );
  }

  final String id;
  final String name;
  final String email;
  final String role;
  final String tenantName;

  AuthUser toEntity() => AuthUser(
    id: id,
    name: name,
    email: email,
    role: role,
    tenantName: tenantName,
  );
}
