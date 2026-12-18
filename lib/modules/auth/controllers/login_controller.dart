import 'package:signals/signals.dart';

import '../../../shared/result.dart';
import '../../../shared/ui_state.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';
import 'session_controller.dart';

/// Sign-in form logic. A factory: one per sign-in screen.
class LoginController {
  LoginController({required this._repository, required this._session});

  final AuthRepository _repository;
  final SessionController _session;

  final _email = signal('');
  final _state = signal<UiState<AuthUser>>(const UiInitial());

  /// Kept after a failure so the user retypes only the password.
  ReadonlySignal<String> get email => _email;
  ReadonlySignal<UiState<AuthUser>> get state => _state;

  /// The server's refusal text (or network text) after a failed sign-in.
  late final ReadonlySignal<String?> errorMessage = computed(
    () => switch (_state.value) {
      UiFailure(:final failure) => failure.message,
      _ => null,
    },
  );

  late final ReadonlySignal<bool> isLoading = computed(
    () => _state.value is UiLoading,
  );

  void setEmail(String value) => _email.value = value;

  /// Signs in; on success the session becomes signed-in (router redirects).
  Future<void> signIn(String password) async {
    if (_state.value is UiLoading) return;
    _state.value = const UiLoading();
    final result = await _repository.login(_email.value, password);
    switch (result) {
      case Ok(:final value):
        // Tokens are already stored, so the session starts even if the screen
        // was left while the request ran.
        if (!_disposed) _state.value = UiSuccess(value);
        _session.signedIn(value);
      case Err(:final failure):
        if (!_disposed) _state.value = UiFailure(failure);
    }
  }

  bool _disposed = false;

  void dispose() {
    _disposed = true;
    errorMessage.dispose();
    isLoading.dispose();
    _email.dispose();
    _state.dispose();
  }
}
