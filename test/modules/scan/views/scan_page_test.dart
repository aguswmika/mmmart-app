import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mmmart_app/app/di.dart';
import 'package:mmmart_app/app/router.dart';
import 'package:mmmart_app/app/theme.dart';
import 'package:mmmart_app/modules/auth/controllers/session_controller.dart';
import 'package:mmmart_app/modules/auth/repositories/auth_repository.dart';
import 'package:mmmart_app/modules/scan/controllers/scan_controller.dart';
import 'package:mmmart_app/modules/scan/views/pages/scan_page.dart';
import 'package:mmmart_app/modules/stock/repositories/fake_stock_repository.dart';
import 'package:mmmart_app/modules/stock/views/pages/product_detail_page.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/network/session_expired_notifier.dart';

import '../../stock/views/stock_test_setup.dart';

void main() {
  late FakeStockRepository repo;
  late SessionController session;
  late void Function(String) emit;
  late VoidCallback denyCamera;
  late GoRouter router;

  Future<void> pumpScan(WidgetTester tester) async {
    await getIt.reset();
    repo = FakeStockRepository();
    final auth = FakeAuthRepository();
    session = SessionController(
      repository: auth,
      sessionExpired: SessionExpiredNotifier(),
    );
    registerStockDi(getIt, repo);
    getIt.registerFactory<ScanController>(() => ScanController(repo));
    await auth.login('dita@senja.test', 'rahasia123');
    await session.restore();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: AppRoutes.scan,
          builder: (_, _) => ScanPage(
            scannerBuilder: (context, onCode, onDenied) {
              emit = onCode;
              denyCamera = onDenied;
              return const ColoredBox(
                color: Colors.black,
                child: SizedBox.expand(),
              );
            },
          ),
        ),
        GoRoute(
          path: AppRoutes.productDetail,
          builder: (_, state) => ProductDetailPage(
            session: session,
            productId: state.pathParameters['id']!,
            highlightedVariantId: state.uri.queryParameters['variant'],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: appTheme, routerConfig: router),
    );
    router.push(AppRoutes.scan);
    await tester.pumpAndSettle();
  }

  testWidgets('unknown code shows the message and scanning continues', (
    tester,
  ) async {
    await pumpScan(tester);
    emit('NOPE-1');
    await tester.pumpAndSettle();
    expect(find.text('SKU tidak ditemukan'), findsOneWidget);
    expect(repo.skuCalls, 1);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('SKU tidak ditemukan'), findsNothing);

    emit('NOPE-2');
    await tester.pumpAndSettle();
    expect(repo.skuCalls, 2);
    expect(find.text('SKU tidak ditemukan'), findsOneWidget);

    // The message clears by itself and the camera keeps working.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('SKU tidak ditemukan'), findsNothing);
  });

  testWidgets('known code opens the detail with that size marked', (
    tester,
  ) async {
    await pumpScan(tester);
    emit('KS-PTH-M');
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(find.text('Dipilih'), findsOneWidget);

    // Back returns to a fresh scan screen.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(ScanPage), findsOneWidget);
    emit('KS-PTH-M');
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
  });

  testWidgets('lookup failure shows retry', (tester) async {
    await pumpScan(tester);
    repo.failure = const NetworkFailure();
    emit('KS-HTM-XS');
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);
    repo.failure = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
  });

  testWidgets('permission refused shows typed entry that opens the detail', (
    tester,
  ) async {
    await pumpScan(tester);
    denyCamera();
    await tester.pumpAndSettle();
    expect(find.text('Kamera tidak diizinkan'), findsOneWidget);
    expect(find.text('Arahkan kamera ke label QR produk'), findsNothing);

    await tester.enterText(find.byType(TextField), 'KS-HTM-XS');
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(find.text('Dipilih'), findsOneWidget);
  });

  testWidgets('typed unknown SKU shows the message', (tester) async {
    await pumpScan(tester);
    await tester.enterText(find.byType(TextField), 'ZZZ');
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();
    expect(find.text('SKU tidak ditemukan'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
