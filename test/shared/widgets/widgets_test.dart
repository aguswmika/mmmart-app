import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mmmart_app/app/theme.dart';
import 'package:mmmart_app/shared/widgets/glass_surface.dart';
import 'package:mmmart_app/shared/widgets/size_list.dart';
import 'package:mmmart_app/shared/widgets/status_tag.dart';

const _sizes = ['XS', 'S', 'M', 'L', 'XL', '2XL', '3XL'];

List<SizeRowData> _rows() => [
  for (var i = 0; i < _sizes.length; i++)
    SizeRowData(
      id: 's$i',
      size: _sizes[i],
      booth: i == 6 ? 0 : i * 3 + 1,
      warehouse: 10,
    ),
];

Widget _app(Widget child, {MediaQueryData? media}) {
  Widget body = Scaffold(body: SingleChildScrollView(child: child));
  if (media != null) body = MediaQuery(data: media, child: body);
  return MaterialApp(theme: appTheme, home: body);
}

void main() {
  group('StatusTag', () {
    Future<void> pump(WidgetTester t, int qty) =>
        t.pumpWidget(_app(StatusTag(boothQty: qty)));

    testWidgets('0 is Habis', (t) async {
      await pump(t, 0);
      expect(find.text('Habis'), findsOneWidget);
    });
    testWidgets('1 and 5 are Menipis', (t) async {
      await pump(t, 1);
      expect(find.text('Menipis'), findsOneWidget);
      await pump(t, 5);
      expect(find.text('Menipis'), findsOneWidget);
    });
    testWidgets('6 shows nothing', (t) async {
      await pump(t, 6);
      expect(find.text('Habis'), findsNothing);
      expect(find.text('Menipis'), findsNothing);
    });
  });

  group('SizeList', () {
    testWidgets('shows seven sizes in the given order', (t) async {
      await t.pumpWidget(
        _app(SizeList(rows: _rows(), highlightedSizeId: 's2')),
      );
      final ys = [for (final s in _sizes) t.getTopLeft(find.text(s)).dy];
      expect([...ys]..sort(), ys);
      expect(find.text('3XL'), findsOneWidget);
      expect(find.text('Habis'), findsOneWidget);
    });

    testWidgets('does not overflow at large text scale', (t) async {
      await t.pumpWidget(
        _app(
          SizeList(rows: _rows()),
          media: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(2.0),
          ),
        ),
      );
      expect(t.takeException(), isNull);
    });
  });

  group('GlassSurface', () {
    testWidgets('is translucent without blur by default', (t) async {
      await t.pumpWidget(_app(const GlassSurface(child: Text('x'))));
      expect(find.byType(BackdropFilter), findsNothing);
      final box = t.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(GlassSurface),
          matching: find.byType(DecoratedBox),
        ),
      );
      final color = (box.decoration as BoxDecoration).color!;
      expect(color.a, lessThan(1));
    });

    testWidgets('solid and unblurred in high contrast', (t) async {
      await t.pumpWidget(
        _app(
          BackdropGroup(child: GlassSurface(blur: true, child: Text('x'))),
          media: const MediaQueryData(size: Size(390, 844), highContrast: true),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      final box = t.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(GlassSurface),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((box.decoration as BoxDecoration).color!.a, 1.0);
    });

    testWidgets('blur uses a backdrop filter normally', (t) async {
      await t.pumpWidget(
        _app(BackdropGroup(child: GlassSurface(blur: true, child: Text('x')))),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
    });
  });
}
