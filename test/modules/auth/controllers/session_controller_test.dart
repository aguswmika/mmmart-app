import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/auth/controllers/session_controller.dart';
import 'package:mmmart_app/modules/auth/entities/auth_user.dart';
import 'package:mmmart_app/modules/auth/repositories/auth_repository.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/network/api_client.dart';
import 'package:mmmart_app/shared/network/api_config.dart';
import 'package:mmmart_app/shared/network/session_expired_notifier.dart';
import 'package:mmmart_app/shared/result.dart';
import 'package:mmmart_app/shared/storage/token_storage.dart';

import 'scripted_auth_repository.dart';

const _supervisor = AuthUser(
  id: 'u-1',
  name: 'Made Supervisor',
  email: 'supervisor@kaossenja.test',
  role: 'tenant_supervisor',
  tenantName: 'Kaos Senja',
);

/// Lets queued microtasks and broadcast-stream events run. No timers.
Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.value();
  }
}

/// Adapter whose every request fails as if the device were offline.
class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'offline',
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late ScriptedAuthRepository repo;
  late SessionExpiredNotifier expired;
  late SessionController session;

  setUp(() {
    repo = ScriptedAuthRepository();
    expired = SessionExpiredNotifier();
    session = SessionController(repository: repo, sessionExpired: expired);
  });

  tearDown(() async {
    await expired.dispose();
  });

  group('restore', () {
    test('before restore() the session is SessionRestoring', () {
      expect(session.state.value, isA<SessionRestoring>());
    });

    test(
      'Scenario: a stored session that checks out becomes SessionSignedIn',
      () async {
        repo.onRestore = () async => Ok(_supervisor);

        await session.restore();

        expect(session.state.value, isA<SessionSignedIn>());
        expect((session.state.value as SessionSignedIn).user, _supervisor);
      },
    );

    test('no stored session becomes SessionSignedOut', () async {
      repo.onRestore = () async => const Ok(null);

      await session.restore();

      expect(session.state.value, isA<SessionSignedOut>());
    });

    test('an unrenewable session becomes SessionSignedOut', () async {
      repo.onRestore = () async =>
          Err(const UnauthorizedFailure('Sesi sudah berakhir'));

      await session.restore();

      expect(session.state.value, isA<SessionSignedOut>());
    });

    test(
      'offline check becomes SessionRestoreFailed, and a retry signs in',
      () async {
        repo.onRestore = () async => Err(const NetworkFailure());

        await session.restore();

        final failed = session.state.value;
        expect(failed, isA<SessionRestoreFailed>());
        expect((failed as SessionRestoreFailed).failure, isA<NetworkFailure>());

        repo.onRestore = () async => Ok(_supervisor);
        await session.restore();

        expect(session.state.value, isA<SessionSignedIn>());
        expect(repo.restoreCalls, 2);
      },
    );

    test(
      'an expiry notice during the check wins over a later restore answer',
      () async {
        final gate = Completer<Result<AuthUser?>>();
        repo.onRestore = () => gate.future;

        final pending = session.restore();
        expired.notify();
        await _settle();
        expect(session.state.value, isA<SessionSignedOut>());

        gate.complete(Ok(_supervisor));
        await pending;

        expect(session.state.value, isA<SessionSignedOut>());
      },
    );
  });

  group('signedIn', () {
    test('after a successful sign-in the state is SessionSignedIn', () {
      session.signedIn(_supervisor);

      expect((session.state.value as SessionSignedIn).user, _supervisor);
    });
  });

  group('signOut', () {
    test(
      'runs the hooks, shows sign-in and asks the repository to log out',
      () async {
        var hookRuns = 0;
        session.addSignOutHook(() => hookRuns++);
        session.signedIn(_supervisor);

        await session.signOut();

        expect(hookRuns, 1);
        expect(session.state.value, isA<SessionSignedOut>());
        expect(repo.logoutCalls, 1);
      },
    );

    test(
      'Scenario: No network: signing out offline shows sign-in, runs the hooks '
      'and clears the tokens',
      () async {
        final tokens = InMemoryTokenStorage(
          accessToken: 'old',
          refreshToken: 'r1',
        );
        final client = ApiClient(
          config: ApiConfig('https://api.test'),
          tokens: tokens,
          sessionExpired: expired,
          adapter: _OfflineAdapter(),
        );
        final realRepo = AuthRepositoryImpl(dio: client.dio, tokens: tokens);
        final offline = SessionController(
          repository: realRepo,
          sessionExpired: expired,
        );
        var hookRuns = 0;
        offline.addSignOutHook(() => hookRuns++);
        offline.signedIn(_supervisor);

        await offline.signOut();

        expect(offline.state.value, isA<SessionSignedOut>());
        expect(hookRuns, 1);
        expect(await tokens.readAccessToken(), isNull);
        expect(await tokens.readRefreshToken(), isNull);
        offline.dispose();
      },
    );

    test(
      'a hook that throws does not stop the other hooks or the sign-out',
      () async {
        var laterHookRan = false;
        session.addSignOutHook(() => throw StateError('hook gagal'));
        session.addSignOutHook(() => laterHookRan = true);
        session.signedIn(_supervisor);

        await session.signOut();

        expect(laterHookRan, isTrue);
        expect(session.state.value, isA<SessionSignedOut>());
      },
    );

    test('a hook removed with the returned function does not run', () async {
      var removedRan = false;
      final remove = session.addSignOutHook(() => removedRan = true);
      remove();
      session.signedIn(_supervisor);

      await session.signOut();

      expect(removedRan, isFalse);
    });
  });

  group('session expiry', () {
    test('Scenario: session ended while signed in shows sign-in and runs the hooks', () async {
      var hookRuns = 0;
      session.addSignOutHook(() => hookRuns++);
      session.signedIn(_supervisor);

      expired.notify();
      await _settle();

      expect(session.state.value, isA<SessionSignedOut>());
      expect(hookRuns, 1);
    });

    test(
      'an expiry notice while already signed out does not run the hooks',
      () async {
        var hookRuns = 0;
        session.addSignOutHook(() => hookRuns++);
        repo.onRestore = () async => const Ok(null);
        await session.restore();

        expired.notify();
        await _settle();

        expect(hookRuns, 0);
        expect(session.state.value, isA<SessionSignedOut>());
      },
    );
  });

  group('dispose', () {
    test('disposes the state and stops listening to expiry notices', () async {
      final local = SessionController(
        repository: repo,
        sessionExpired: expired,
      );
      local.signedIn(_supervisor);

      local.dispose();
      expect(local.state.disposed, isTrue);

      // The subscription is cancelled: a notice must not write to the
      // disposed signal (that would surface as an uncaught async error).
      expired.notify();
      await _settle();
    });
  });
}
