import 'package:mmmart_app/modules/auth/entities/auth_user.dart';
import 'package:mmmart_app/modules/auth/repositories/auth_repository.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/result.dart';

/// Hand-written [AuthRepository] whose answers each test scripts. An unscripted
/// call answers `Err(UnknownFailure)` so a missing script is visible.
class ScriptedAuthRepository implements AuthRepository {
  Future<Result<AuthUser>> Function(String email, String password)? onLogin;
  Future<Result<AuthUser?>> Function()? onRestore;
  Future<void> Function()? onLogout;

  final loginCalls = <(String, String)>[];
  int restoreCalls = 0;
  int logoutCalls = 0;

  @override
  Future<Result<AuthUser>> login(String email, String password) {
    loginCalls.add((email, password));
    final script = onLogin;
    if (script == null) {
      return Future.value(Err<AuthUser>(const UnknownFailure()));
    }
    return script(email, password);
  }

  @override
  Future<Result<AuthUser?>> restore() {
    restoreCalls++;
    final script = onRestore;
    if (script == null) {
      return Future.value(Err<AuthUser?>(const UnknownFailure()));
    }
    return script();
  }

  @override
  Future<void> logout() {
    logoutCalls++;
    return onLogout?.call() ?? Future<void>.value();
  }
}
