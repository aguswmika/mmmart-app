import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mmmart_app/app/di.dart';
import 'package:mmmart_app/main.dart';
import 'package:mmmart_app/modules/auth/controllers/login_controller.dart';
import 'package:mmmart_app/modules/auth/controllers/session_controller.dart';
import 'package:mmmart_app/modules/auth/repositories/auth_repository.dart';
import 'package:mmmart_app/shared/network/session_expired_notifier.dart';
import 'package:mmmart_app/modules/stock/repositories/fake_stock_repository.dart';
import 'package:mmmart_app/shared/storage/token_storage.dart';

import '../stock/views/stock_test_setup.dart';

void main() {
  late FakeAuthRepository repo;
  late SessionExpiredNotifier expired;
  late SessionController session;

  Future<void> pumpApp(WidgetTester tester) async {
    await getIt.reset();
    repo = FakeAuthRepository();
    expired = SessionExpiredNotifier();
    session = SessionController(repository: repo, sessionExpired: expired);
    getIt
      ..registerSingleton<TokenStorage>(InMemoryTokenStorage())
      ..registerSingleton<SessionController>(session)
      ..registerFactory<LoginController>(
        () => LoginController(repository: repo, session: session),
      );
    registerStockDi(getIt, FakeStockRepository());
    await session.restore();
    await tester.pumpWidget(MMMartApp(session: session));
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextField).at(0), 'dita@senja.test');
    await tester.enterText(find.byType(TextField).at(1), password);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
  }

  testWidgets('signed-out app shows login', (tester) async {
    await pumpApp(tester);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
  });

  testWidgets('wrong password shows server message and keeps email', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester, 'salah');

    expect(find.text('Email atau kata sandi salah'), findsOneWidget);
    expect(find.text('dita@senja.test'), findsOneWidget);
  });

  testWidgets('correct password opens the shell with user name', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester, 'rahasia123');

    expect(find.text('Made Supervisor'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets('session expiry returns to login', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'rahasia123');

    expired.notify();
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('sign out shows login and clears the session', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'rahasia123');

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
    expect(repo.logoutCalls, 1);
    expect(repo.signedInUser, isNull);
  });
}
