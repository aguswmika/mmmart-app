import 'dart:async';

import 'package:signals/signals.dart';

import '../../../shared/failure.dart';
import '../../../shared/network/session_expired_notifier.dart';
import '../../../shared/result.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

sealed class SessionState {
  const SessionState();
}

/// Not known yet: the app has just started and [SessionController.restore]
/// has not finished. Show a splash.
final class SessionRestoring extends SessionState {
  const SessionRestoring();
}

final class SessionSignedOut extends SessionState {
  const SessionSignedOut();
}

final class SessionSignedIn extends SessionState {
  const SessionSignedIn(this.user);

  final AuthUser user;
}

/// Tokens exist but the account could not be checked (offline, server down).
/// The session is kept; show [failure] with a retry that calls `restore()`.
final class SessionRestoreFailed extends SessionState {
  const SessionRestoreFailed(this.failure);

  final Failure failure;
}

/// App-wide session. A get_it singleton; the router guards on [state].
class SessionController {
  SessionController({
    required this._repository,
    required SessionExpiredNotifier sessionExpired,
  }) {
    _expiredSub = sessionExpired.stream.listen((_) => _expire());
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _expiredSub;

  final _state = signal<SessionState>(const SessionRestoring());
  ReadonlySignal<SessionState> get state => _state;

  /// Functions run on sign-out and expiry so other controllers can clear the
  /// data they loaded. Add with [addSignOutHook].
  final _onSignOut = <void Function()>[];

  /// Registers [hook]; returns a function that removes it.
  void Function() addSignOutHook(void Function() hook) {
    _onSignOut.add(hook);
    return () => _onSignOut.remove(hook);
  }

  /// Checks the stored session. Call once at app start (and to retry after
  /// [SessionRestoreFailed]).
  Future<void> restore() async {
    _state.value = const SessionRestoring();
    final result = await _repository.restore();
    // An expiry notice during the check wins.
    if (_state.value is! SessionRestoring) return;
    _state.value = switch (result) {
      Ok(value: final user?) => SessionSignedIn(user),
      Ok() => const SessionSignedOut(),
      Err(failure: UnauthorizedFailure()) => const SessionSignedOut(),
      Err(:final failure) => SessionRestoreFailed(failure),
    };
  }

  /// Called by `LoginController` after a successful sign-in.
  void signedIn(AuthUser user) => _state.value = SessionSignedIn(user);

  /// Clears tokens and loaded data and shows sign-in, even offline.
  Future<void> signOut() async {
    _runHooks();
    _state.value = const SessionSignedOut();
    await _repository.logout();
  }

  void _expire() {
    if (_state.value is SessionSignedOut) return;
    _runHooks();
    _state.value = const SessionSignedOut();
  }

  void _runHooks() {
    for (final hook in List.of(_onSignOut)) {
      try {
        hook();
      } catch (_) {
        // One failing hook must not stop sign-out.
      }
    }
  }

  void dispose() {
    _expiredSub.cancel();
    _onSignOut.clear();
    _state.dispose();
  }
}
