/// The signed-in supervisor.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.tenantName,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String tenantName;

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.id == id &&
      other.name == name &&
      other.email == email &&
      other.role == role &&
      other.tenantName == tenantName;

  @override
  int get hashCode => Object.hash(id, name, email, role, tenantName);
}
