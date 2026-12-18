import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/stock/controllers/product_detail_controller.dart';
import 'package:mmmart_app/modules/stock/entities/product_detail.dart';
import 'package:mmmart_app/modules/stock/entities/variant.dart';
import 'package:mmmart_app/shared/failure.dart';
import 'package:mmmart_app/shared/result.dart';
import 'package:mmmart_app/shared/ui_state.dart';
import 'package:signals/signals.dart';

import 'scripted_stock_repository.dart';

const _sizes = ['XS', 'S', 'M', 'L', 'XL', '2XL', '3XL'];

Variant _v(
  String id,
  String color,
  String size, {
  int booth = 1,
  String? photo,
}) => Variant(
  id: id,
  sku: 'SKU-$id',
  color: color,
  size: size,
  price: 125000,
  booth: booth,
  warehouse: 0,
  photoUrl: photo,
  thumbUrl: photo == null ? null : '$photo/thumb',
);

/// Hitam first with seven sizes (XS to 3XL, one of them with no photo of its
/// own), then Putih with two sizes. Server order: colour runs, sizes ranked.
ProductDetail _product() => ProductDetail(
  id: 'prod-logo',
  name: 'Kaos Senja Logo',
  variants: [
    for (final s in _sizes)
      _v(
        'htm-${s.toLowerCase()}',
        'Hitam',
        s,
        booth: 4,
        photo: '/api/v1/photos/hitam',
      ),
    _v('pth-m', 'Putih', 'M', booth: 9, photo: '/api/v1/photos/putih'),
    _v('pth-l', 'Putih', 'L', booth: 2, photo: '/api/v1/photos/putih'),
  ],
);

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
  late ScriptedStockRepository repo;

  setUp(() {
    repo = ScriptedStockRepository()..onGet = (id) async => Ok(_product());
  });

  group('ProductDetailController', () {
    test(
      'Scenario: load shows loading then the product, with loadedAt',
      () async {
        final controller = ProductDetailController(
          repo,
          'prod-logo',
          now: () => _at(4),
        );
        final kinds = _record(controller.state);

        await controller.load();

        expect(kinds, ['initial', 'loading', 'success']);
        expect(controller.loadedAt.value, _at(4));
        expect(repo.getIds, ['prod-logo']);
      },
    );

    test('colours are listed in the server order', () async {
      final controller = ProductDetailController(repo, 'prod-logo');

      await controller.load();

      expect(controller.colors.value, ['Hitam', 'Putih']);
    });

    test(
      'Scenario: seven sizes are listed in order XS to 3XL for the colour',
      () async {
        final controller = ProductDetailController(repo, 'prod-logo');

        await controller.load();

        expect(controller.selectedColor.value, 'Hitam');
        expect(
          controller.selectedVariants.value.map((v) => v.size).toList(),
          _sizes,
        );
      },
    );

    test('without a scan the first colour is selected', () async {
      final controller = ProductDetailController(repo, 'prod-logo');

      await controller.load();

      expect(controller.selectedColor.value, 'Hitam');
      expect(controller.highlightedVariantId.value, isNull);
    });

    test(
      'Scenario: a scanned variant selects its colour and is marked',
      () async {
        final controller = ProductDetailController(
          repo,
          'prod-logo',
          highlightedVariantId: 'pth-l',
        );

        await controller.load();

        expect(controller.selectedColor.value, 'Putih');
        expect(controller.highlightedVariantId.value, 'pth-l');
        expect(controller.selectedVariants.value.map((v) => v.id).toList(), [
          'pth-m',
          'pth-l',
        ]);
      },
    );

    test(
      'a scanned variant that no longer exists falls back to the first colour',
      () async {
        final controller = ProductDetailController(
          repo,
          'prod-logo',
          highlightedVariantId: 'gone',
        );

        await controller.load();

        expect(controller.selectedColor.value, 'Hitam');
      },
    );

    test('selectColor changes the rows to that colour', () async {
      final controller = ProductDetailController(repo, 'prod-logo');
      await controller.load();

      controller.selectColor('Putih');

      expect(controller.selectedColor.value, 'Putih');
      expect(controller.selectedVariants.value.map((v) => v.size).toList(), [
        'M',
        'L',
      ]);
    });

    test('selectColor with an unknown colour is ignored', () async {
      final controller = ProductDetailController(repo, 'prod-logo');
      await controller.load();

      controller.selectColor('Biru');

      expect(controller.selectedColor.value, 'Hitam');
    });

    test('selectColor before the product is loaded is ignored', () {
      final controller = ProductDetailController(repo, 'prod-logo');

      controller.selectColor('Hitam');

      expect(controller.selectedColor.value, isNull);
      expect(controller.selectedVariants.value, isEmpty);
      expect(controller.colors.value, isEmpty);
    });

    test('the photo follows the selected colour', () async {
      final controller = ProductDetailController(repo, 'prod-logo');
      await controller.load();
      expect(controller.selectedPhotoUrl.value, '/api/v1/photos/hitam');

      controller.selectColor('Putih');

      expect(controller.selectedPhotoUrl.value, '/api/v1/photos/putih');
    });

    test(
      'Scenario: opening a product offline shows the failure, then retry works',
      () async {
        repo.onGet = (id) async => Err(const NetworkFailure());
        final controller = ProductDetailController(
          repo,
          'prod-logo',
          highlightedVariantId: 'pth-m',
        );
        final kinds = _record(controller.state);

        await controller.load();

        expect(kinds, ['initial', 'loading', 'failure']);
        expect(controller.selectedColor.value, isNull);
        expect(controller.loadedAt.value, isNull);
        expect(controller.selectedVariants.value, isEmpty);

        repo.onGet = (id) async => Ok(_product());
        await controller.load();

        expect(_kindOf(controller.state.value), 'success');
        expect(controller.selectedColor.value, 'Putih');
        expect(controller.loadedAt.value, isNotNull);
      },
    );

    test('refresh keeps the rows on screen until the answer arrives', () async {
      final controller = ProductDetailController(repo, 'prod-logo');
      await controller.load();
      final kinds = _record(controller.state);

      final gate = Completer<Result<ProductDetail>>();
      repo.onGet = (id) => gate.future;
      final pending = controller.refresh();

      expect(kinds, ['success']);
      expect(controller.selectedVariants.value, hasLength(7));

      gate.complete(Ok(_product()));
      await pending;
      expect(controller.selectedVariants.value, hasLength(7));
    });

    test(
      'clear() drops the product, the colour, the highlight and loadedAt',
      () async {
        final controller = ProductDetailController(
          repo,
          'prod-logo',
          highlightedVariantId: 'pth-m',
          now: () => _at(4),
        );
        await controller.load();

        controller.clear();

        expect(_kindOf(controller.state.value), 'initial');
        expect(controller.selectedColor.value, isNull);
        expect(controller.highlightedVariantId.value, isNull);
        expect(controller.loadedAt.value, isNull);
      },
    );

    test(
      'dispose() disposes the signals and ignores an answer in flight',
      () async {
        final gate = Completer<Result<ProductDetail>>();
        repo.onGet = (id) => gate.future;
        final controller = ProductDetailController(repo, 'prod-logo');

        final pending = controller.load();
        controller.dispose();
        gate.complete(Ok(_product()));

        await expectLater(pending, completes);
        expect(controller.state.disposed, isTrue);
        expect(controller.selectedColor.disposed, isTrue);
        expect(controller.loadedAt.disposed, isTrue);
        expect(controller.highlightedVariantId.disposed, isTrue);
        expect(controller.selectedVariants.disposed, isTrue);
        expect(controller.colors.disposed, isTrue);
      },
    );
  });
}
