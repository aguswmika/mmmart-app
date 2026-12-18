import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/shared/network/api_config.dart';
import 'package:mmmart_app/shared/network/api_envelope.dart';

void main() {
  test('parses a success envelope', () {
    final e = ApiEnvelope.fromJson({
      'data': {'id': '1'},
      'is_error': false,
      'http_status': 200,
    });
    expect(e.isError, isFalse);
    expect(e.httpStatus, 200);
    expect(e.data, {'id': '1'});
    expect(e.message, isNull);
  });

  test('parses an error and strips the Request-ID suffix', () {
    final e = ApiEnvelope.fromJson({
      'data': null,
      'is_error': true,
      'http_status': 404,
      'message': 'Produk tidak ditemukan [Request-ID: 01a28773-8817-71eb-bd56-edd86056cf9c]',
    });
    expect(e.isError, isTrue);
    expect(e.data, isNull);
    expect(e.message, 'Produk tidak ditemukan');
    expect(e.requestId, '01a28773-8817-71eb-bd56-edd86056cf9c');
  });

  test('keeps a message without suffix', () {
    expect(ApiEnvelope.splitMessage('Halo').message, 'Halo');
  });

  test('rejects a body that is not an envelope', () {
    expect(() => ApiEnvelope.fromJson('x'), throwsFormatException);
    expect(() => ApiEnvelope.fromJson({'data': 1}), throwsFormatException);
  });

  test('release builds accept https only', () {
    expect(
      () => ApiConfig('http://10.0.2.2:8080', isRelease: true),
      throwsStateError,
    );
    expect(
      ApiConfig('https://a.test/', isRelease: true).baseUrl,
      'https://a.test',
    );
    expect(
      ApiConfig('http://10.0.2.2:8080', isRelease: false).baseUrl,
      'http://10.0.2.2:8080',
    );
    expect(() => ApiConfig('', isRelease: false), throwsStateError);
  });
}
