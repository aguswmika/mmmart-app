import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/main.dart';

void main() {
  testWidgets('shows the app name', (tester) async {
    await tester.pumpWidget(const MMMartApp());

    expect(find.text('MMMart'), findsOneWidget);
  });
}
