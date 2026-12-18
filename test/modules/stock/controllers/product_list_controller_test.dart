import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/stock/controllers/product_list_controller.dart';
import 'package:mmmart_app/modules/stock/entities/product_summary.dart';
import 'package:mmmart_app/modules/stock/repositories/fake_stock_repository.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/result.dart';
import 'package:mmmart_app/shared/ui_state.dart';
import 'package:signals/signals.dart';

import 'scripted_stock_repository.dart';

ProductSummary _p(String name, {int booth = 1}) => ProductSummary(
  id: name.toLowerCase().replaceAll(' ', '-'),
  name: name,
  colorCount: 1,
  sizeCount: 1,
  booth: booth,
  warehouse: 0,
);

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

DateTime _at(int hour) => DateTime.utc(2026, 12, 18, hour);

void main() {
  group('ProductListController', () {
    test(
      'Scenario: first load shows loading, then the products and loadedAt',
      () async {
        final repo = FakeStockRepository(
          products: FakeStockRepository.sampleProducts(),
        );
        final controller = ProductListController(repo, now: () => _at(4));
        final kinds = _record(controller.state);

        await controller.load();

        expect(kinds, ['initial', 'loading', 'success']);
        final data =
            (controller.state.value as UiSuccess<List<ProductSummary>>).data;
        expect(data.map((p) => p.name), [
          'Kaos Senja Logo',
          'Stiker Senja',
          'Tas Kanvas Senja',
        ]);
        expect(controller.loadedAt.value, _at(4));
        expect(repo.listCalls, 1);
      },
    );

    test(
      'search matches the name case-insensitively and ignores spaces',
      () async {
        final repo = FakeStockRepository(
          products: FakeStockRepository.sampleProducts(),
        );
        final controller = ProductListController(repo, now: () => _at(4));
        await controller.load();

        controller.setQuery('  KANVAS  ');

        expect(controller.filtered.value.map((p) => p.name), [
          'Tas Kanvas Senja',
        ]);
        expect(controller.query.value, '  KANVAS  ');
      },
    );

    test('an empty search shows every product again', () async {
      final repo = FakeStockRepository(
        products: FakeStockRepository.sampleProducts(),
      );
      final controller = ProductListController(repo, now: () => _at(4));
      await controller.load();
      controller.setQuery('stiker');

      controller.setQuery('');

      expect(controller.filtered.value, hasLength(3));
    });

    test('a search with no match gives an empty list, not an error', () async {
      final repo = FakeStockRepository(
        products: FakeStockRepository.sampleProducts(),
      );
      final controller = ProductListController(repo, now: () => _at(4));
      await controller.load();

      controller.setQuery('tidak ada');

      expect(controller.filtered.value, isEmpty);
      expect(_kindOf(controller.state.value), 'success');
    });

    test('filtered is empty before the first success', () {
      final controller = ProductListController(
        FakeStockRepository(),
        now: () => _at(4),
      );

      controller.setQuery('kaos');

      expect(controller.filtered.value, isEmpty);
    });

    test('Scenario: No network: offline load shows the failure, then retry '
        'shows the products', () async {
      final repo = FakeStockRepository(
        products: FakeStockRepository.sampleProducts(),
        failure: const NetworkFailure(),
      );
      final controller = ProductListController(repo, now: () => _at(4));
      final kinds = _record(controller.state);

      await controller.load();

      expect(kinds, ['initial', 'loading', 'failure']);
      expect(
        (controller.state.value as UiFailure<List<ProductSummary>>).failure,
        isA<NetworkFailure>(),
      );
      expect(controller.loadedAt.value, isNull);

      repo.failure = null;
      await controller.load();

      expect(_kindOf(controller.state.value), 'success');
      expect(controller.loadedAt.value, _at(4));
    });

    test('refresh keeps the list on screen until the answer arrives', () async {
      final repo = ScriptedStockRepository();
      final controller = ProductListController(repo, now: () => _at(4));
      repo.onList = () async => Ok([_p('Kaos Senja Logo')]);
      await controller.load();
      final kinds = _record(controller.state);

      final gate = Completer<Result<List<ProductSummary>>>();
      repo.onList = () => gate.future;
      final pending = controller.refresh();

      expect(kinds, ['success'], reason: 'no loading flash on refresh');
      expect(controller.filtered.value.single.name, 'Kaos Senja Logo');

      gate.complete(Ok([_p('Stiker Senja')]));
      await pending;
      expect(controller.filtered.value.single.name, 'Stiker Senja');
    });

    test(
      'a failed refresh replaces the list with a failure, never stale zeros',
      () async {
        final repo = ScriptedStockRepository();
        final controller = ProductListController(repo, now: () => _at(4));
        repo.onList = () async => Ok([_p('Kaos Senja Logo')]);
        await controller.load();

        repo.onList = () async => Err(const NetworkFailure());
        await controller.refresh();

        expect(_kindOf(controller.state.value), 'failure');
        expect(controller.loadedAt.value, isNull);
        expect(controller.filtered.value, isEmpty);
      },
    );

    test('clear() drops the products, the query and loadedAt', () async {
      final repo = FakeStockRepository(
        products: FakeStockRepository.sampleProducts(),
      );
      final controller = ProductListController(repo, now: () => _at(4));
      await controller.load();
      controller.setQuery('stiker');

      controller.clear();

      expect(_kindOf(controller.state.value), 'initial');
      expect(controller.query.value, '');
      expect(controller.loadedAt.value, isNull);
    });

    test('an answer still in flight after clear() is ignored', () async {
      final repo = ScriptedStockRepository();
      final controller = ProductListController(repo, now: () => _at(4));
      final gate = Completer<Result<List<ProductSummary>>>();
      repo.onList = () => gate.future;

      final pending = controller.load();
      controller.clear();
      gate.complete(Ok([_p('Kaos Senja Logo')]));
      await pending;

      expect(_kindOf(controller.state.value), 'initial');
    });

    test(
      'dispose() disposes the signals and ignores an answer in flight',
      () async {
        final repo = ScriptedStockRepository();
        final controller = ProductListController(repo, now: () => _at(4));
        final gate = Completer<Result<List<ProductSummary>>>();
        repo.onList = () => gate.future;

        final pending = controller.load();
        controller.dispose();
        gate.complete(Ok([_p('Kaos Senja Logo')]));

        await expectLater(pending, completes);
        expect(controller.state.disposed, isTrue);
        expect(controller.query.disposed, isTrue);
        expect(controller.loadedAt.disposed, isTrue);
        expect(controller.filtered.disposed, isTrue);
      },
    );
  });
}
