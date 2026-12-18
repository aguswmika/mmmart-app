import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/app/router.dart';

void main() {
  test('route paths are stable', () {
    expect(AppRoutes.login, '/login');
    expect(AppRoutes.home, '/');
  });
}
