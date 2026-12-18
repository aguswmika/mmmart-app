import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/stock/controllers/home_controller.dart';
import 'package:mmmart_app/modules/stock/entities/product_detail.dart';
import 'package:mmmart_app/modules/stock/entities/product_summary.dart';
import 'package:mmmart_app/modules/stock/entities/restock_item.dart';
import 'package:mmmart_app/modules/stock/entities/variant.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/result.dart';
import 'package:mmmart_app/shared/ui_state.dart';
import 'package:signals/signals.dart';

import 'scripted_stock_repository.dart';

Variant _v(String id, String color, String size, int booth) => Variant(
  id: id,
  sku: 'SKU-$id',
  color: color,
  size: size,
  price: 125000,
  booth: booth,
  warehouse: 10,
);

ProductDetail _detail(String id, String name, List<Variant> variants) =>
    ProductDetail(id: id, name: name, variants: variants);

ProductSummary _summaryOf(ProductDetail d) => ProductSummary(
  id: d.id,
  name: d.name,
  colorCount: 1,
  sizeCount: 1,
  booth: 0,
  warehouse: 0,
);

/// Three products: two with variants to restock, one fully stocked.
/// Booth quantities: a-s 0 (Habis), a-m 8, a-l 5 (Menipis, boundary),
/// b-s 3 (Menipis), b-m 0 (Habis), c-1 40.
List<ProductDetail> _catalogue() => [
  _detail('prod-a', 'Kaos A', [
    _v('a-s', 'Hitam', 'S', 0),
    _v('a-m', 'Hitam', 'M', 8),
    _v('a-l', 'Putih', 'L', 5),
  ]),
  _detail('prod-b', 'Tas B', [
    _v('b-s', 'Krem', 'S', 3),
    _v('b-m', 'Krem', 'M', 0),
  ]),
  _detail('prod-c', 'Stiker C', [_v('c-1', '', '', 40)]),
];

/// Records the kind of each state the signal passes through, starting with the
/// current value. Effects run synchronously on every change.
List<String> _record<T>(ReadonlySignal<UiState<T>> state) {
  final kinds = <String>[];
  final stop = effect(() => kinds.add(_kindOf(state.value)));
  addTearDown(stop);
  return kinds;
}

String _kindOf<T>(UiState<T> state) => switch (state) {
  UiInitial<T>() => 'initial',
  UiLoading<T>() => 'loading',
  UiSuccess<T>() => 'success',
  UiFailure<T>() => 'failure',
};

List<RestockItem> _restockOf(HomeController c) =>
    (c.state.value as UiSuccess<List<RestockItem>>).data;

/// Repository that serves [products] in full, from the list and by id.
ScriptedStockRepository _repoServing(List<ProductDetail> products) {
  final repo = ScriptedStockRepository()
    ..onList = () async => Ok([for (final p in products) _summaryOf(p)]);
  repo.onGet = (id) async {
    for (final p in products) {
      if (p.id == id) return Ok(p);
    }
    return Err(const NotFoundFailure('Produk tidak ditemukan'));
  };
  return repo;
}

DateTime _at(int hour) => DateTime.utc(2026, 12, 18, hour);

void main() {
  group('HomeController restock list', () {
    test(
      'Scenario: the restock list holds only variants with 5 or fewer at the '
      'booth, the boundary 5 included',
      () async {
        final controller = HomeController(
          _repoServing(_catalogue()),
          now: () => _at(4),
        );

        await controller.load();

        final ids = _restockOf(controller).map((i) => i.variant.id);
        expect(ids, isNot(contains('a-m')));
        expect(ids, isNot(contains('c-1')));
        expect(ids.toSet(), {'a-s', 'b-m', 'b-s', 'a-l'});
      },
    );

    test('Habis (booth 0) comes first, then Menipis by lowest booth', () async {
      final controller = HomeController(
        _repoServing(_catalogue()),
        now: () => _at(4),
      );

      await controller.load();

      final items = _restockOf(controller);
      expect(items.map((i) => i.variant.id), ['a-s', 'b-m', 'b-s', 'a-l']);
      expect(items.take(2).every((i) => i.isOut), isTrue);
      expect(items.skip(2).every((i) => !i.isOut), isTrue);
    });

    test('each restock item names its product and keeps the variant', () async {
      final controller = HomeController(
        _repoServing(_catalogue()),
        now: () => _at(4),
      );

      await controller.load();

      final bS = _restockOf(controller)
          .firstWhere((i) => i.variant.id == 'b-s');
      expect(bS.productId, 'prod-b');
      expect(bS.productName, 'Tas B');
      expect(bS.variant.booth, 3);
    });

    test('the counts split empty (Habis) from low (Menipis)', () async {
      final controller = HomeController(
        _repoServing(_catalogue()),
        now: () => _at(4),
      );

      await controller.load();

      expect(controller.outCount.value, 2);
      expect(controller.lowCount.value, 2);
    });
  });

  group('HomeController states', () {
    test(
      'Scenario: Nothing to restock: an empty success, with zero counts',
      () async {
        final products = [
          _detail('prod-a', 'Kaos A', [_v('a-s', 'Hitam', 'S', 6)]),
          _detail('prod-c', 'Stiker C', [_v('c-1', '', '', 40)]),
        ];
        final controller = HomeController(
          _repoServing(products),
          now: () => _at(4),
        );
        final kinds = _record(controller.state);

        await controller.load();

        expect(kinds, ['initial', 'loading', 'success']);
        expect(_restockOf(controller), isEmpty);
        expect(controller.outCount.value, 0);
        expect(controller.lowCount.value, 0);
        expect(controller.loadedAt.value, _at(4));
      },
    );

    test('a failure in any one product detail fails the whole load (no partial '
        'list)', () async {
      final repo = _repoServing(_catalogue());
      repo.onGet = (id) async {
        if (id == 'prod-b') {
          return Err(const ServerFailure('Server bermasalah.'));
        }
        return Ok(_catalogue().firstWhere((p) => p.id == id));
      };
      final controller = HomeController(repo, now: () => _at(4));
      final kinds = _record(controller.state);

      await controller.load();

      expect(kinds, ['initial', 'loading', 'failure']);
      final failure =
          (controller.state.value as UiFailure<List<RestockItem>>).failure;
      expect(failure, isA<ServerFailure>());
      expect(controller.loadedAt.value, isNull);
      expect(controller.outCount.value, 0);
    });

    test('a failed product list fails the load with that failure', () async {
      final repo = ScriptedStockRepository()
        ..onList = () async => Err(const NetworkFailure());
      final controller = HomeController(repo, now: () => _at(4));

      await controller.load();

      expect(_kindOf(controller.state.value), 'failure');
      expect(repo.getIds, isEmpty);
    });

    test('refresh keeps the restock list until the answer arrives', () async {
      final repo = _repoServing(_catalogue());
      final controller = HomeController(repo, now: () => _at(4));
      await controller.load();
      final kinds = _record(controller.state);

      final gate = Completer<Result<List<ProductSummary>>>();
      repo.onList = () => gate.future;
      final pending = controller.refresh();

      expect(kinds, ['success']);
      expect(_restockOf(controller), hasLength(4));

      gate.complete(const Ok(<ProductSummary>[]));
      await pending;
      expect(_restockOf(controller), isEmpty);
    });

    test('clear() drops the list and loadedAt', () async {
      final controller = HomeController(
        _repoServing(_catalogue()),
        now: () => _at(4),
      );
      await controller.load();

      controller.clear();

      expect(_kindOf(controller.state.value), 'initial');
      expect(controller.loadedAt.value, isNull);
    });

    test(
      'dispose() disposes the signals and ignores an answer in flight',
      () async {
        final repo = ScriptedStockRepository();
        final controller = HomeController(repo, now: () => _at(4));
        final gate = Completer<Result<List<ProductSummary>>>();
        repo.onList = () => gate.future;

        final pending = controller.load();
        controller.dispose();
        gate.complete(const Ok(<ProductSummary>[]));

        await expectLater(pending, completes);
        expect(controller.state.disposed, isTrue);
        expect(controller.loadedAt.disposed, isTrue);
        expect(controller.outCount.disposed, isTrue);
        expect(controller.lowCount.disposed, isTrue);
      },
    );
  });
}
