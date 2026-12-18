import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mmmart_app/app/di.dart';
import 'package:mmmart_app/main.dart';
import 'package:mmmart_app/modules/auth/controllers/session_controller.dart';
import 'package:mmmart_app/modules/auth/repositories/auth_repository.dart';
import 'package:mmmart_app/modules/stock/entities/product_detail.dart';
import 'package:mmmart_app/modules/stock/repositories/fake_stock_repository.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/network/session_expired_notifier.dart';
import 'package:mmmart_app/shared/storage/token_storage.dart';

import 'stock_test_setup.dart';

void main() {
  late FakeStockRepository repo;
  late SessionController session;

  Future<void> pumpApp(
    WidgetTester tester, {
    FakeStockRepository? stock,
    double textScale = 1.0,
  }) async {
    await getIt.reset();
    repo = stock ?? FakeStockRepository();
    final auth = FakeAuthRepository();
    session = SessionController(
      repository: auth,
      sessionExpired: SessionExpiredNotifier(),
    );
    getIt.registerSingleton<TokenStorage>(InMemoryTokenStorage());
    getIt.registerSingleton<SessionController>(session);
    registerStockDi(getIt, repo);
    await auth.login('dita@senja.test', 'rahasia123');
    await session.restore();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MMMartApp(session: session));
    await tester.pumpAndSettle();
  }

  Future<void> openStock(WidgetTester tester) async {
    await tester.tap(find.text('Stok'));
    await tester.pumpAndSettle();
  }

  testWidgets('home lists low variants with counts and load time', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Perlu restok'), findsOneWidget);
    // Hitam/XS is out, Putih/M and Krem/S are low.
    expect(find.text('Habis'), findsWidgets);
    expect(find.text('Hitam / XS · Gudang 20'), findsOneWidget);
    expect(find.text('Putih / M · Gudang 13'), findsOneWidget);
    expect(find.textContaining('Dimuat pukul'), findsOneWidget);
  });

  testWidgets('home shows the empty state when nothing is low', (tester) async {
    final all = FakeStockRepository.sampleProducts();
    final healthy = FakeStockRepository(
      products: [
        ProductDetail(
          id: all[2].id,
          name: all[2].name,
          variants: all[2].variants,
        ),
      ],
    );
    await pumpApp(tester, stock: healthy);
    expect(find.text('Tidak ada yang perlu diisi ulang'), findsOneWidget);
  });

  testWidgets('home offline shows an error with retry, not zeros', (
    tester,
  ) async {
    final offline = FakeStockRepository(failure: const NetworkFailure());
    await pumpApp(tester, stock: offline);
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
    expect(find.text('Habis'), findsNothing);

    offline.failure = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada koneksi internet.'), findsNothing);
    expect(find.text('Perlu restok'), findsOneWidget);
  });

  testWidgets('tapping a restock row opens detail with the size marked', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Putih / M · Gudang 13'));
    await tester.pumpAndSettle();
    expect(find.text('Dipilih'), findsOneWidget);
    expect(find.text('Putih'), findsOneWidget);
  });

  testWidgets('product list shows rows and search filters', (tester) async {
    await pumpApp(tester);
    await openStock(tester);
    expect(find.text('Kaos Senja Logo'), findsOneWidget);
    expect(find.text('Tas Kanvas Senja'), findsOneWidget);
    expect(find.text('Stiker Senja'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tas');
    await tester.pumpAndSettle();
    expect(find.text('Tas Kanvas Senja'), findsOneWidget);
    expect(find.text('Kaos Senja Logo'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Produk tidak ditemukan'), findsOneWidget);
  });

  testWidgets('product list offline shows error then retry succeeds', (
    tester,
  ) async {
    await pumpApp(tester);
    repo.failure = const NetworkFailure();
    await openStock(tester);
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
    expect(find.text('Booth 0'), findsNothing);

    repo.failure = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Kaos Senja Logo'), findsOneWidget);
  });

  testWidgets('detail shows seven rows in order and switches colour', (
    tester,
  ) async {
    await pumpApp(tester);
    await openStock(tester);
    await tester.tap(find.text('Kaos Senja Logo'));
    await tester.pumpAndSettle();

    final sizes = FakeStockRepository.sizes;
    final ys = [for (final s in sizes) tester.getTopLeft(find.text(s)).dy];
    expect(ys, orderedEquals([...ys]..sort()));
    expect(find.text('Hitam'), findsOneWidget);
    expect(find.text('Putih'), findsOneWidget);
    // Hitam/XS is out at the booth.
    expect(find.text('Habis'), findsOneWidget);

    await tester.tap(find.text('Putih'));
    await tester.pumpAndSettle();
    for (final s in sizes) {
      expect(find.text(s), findsOneWidget);
    }
    // Putih/M has 3: Menipis, nothing is out.
    expect(find.text('Habis'), findsNothing);
    expect(find.text('Menipis'), findsOneWidget);
  });

  testWidgets('detail offline shows error, retry loads the rows', (
    tester,
  ) async {
    await pumpApp(tester);
    await openStock(tester);
    repo.failure = const NetworkFailure();
    await tester.tap(find.text('Kaos Senja Logo'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
    expect(find.text('XS'), findsNothing);

    repo.failure = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('XS'), findsOneWidget);
  });

  testWidgets('detail has no overflow at text scale 2.0', (tester) async {
    await pumpApp(tester, textScale: 2.0);
    await openStock(tester);
    await tester.tap(find.text('Kaos Senja Logo'));
    await tester.pumpAndSettle();
    expect(find.text('Booth'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
