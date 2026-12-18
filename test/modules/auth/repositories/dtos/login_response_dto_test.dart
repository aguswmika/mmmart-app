import 'package:flutter_test/flutter_test.dart';
import 'package:mmmart_app/modules/auth/entities/auth_user.dart';
import 'package:mmmart_app/modules/auth/repositories/dtos/auth_user_dto.dart';
import 'package:mmmart_app/modules/auth/repositories/dtos/login_response_dto.dart';

/// `data` of `POST /api/v1/auth/login`, copied from mobile-api.md.
Map<String, Object?> contractLoginData() => {
  'access_token': 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.test-payload',
  'refresh_token':
      '92631ad719872cb1278e486a02e5f8236ee2fde84188f8a820d074f0e9e7c9d2',
  'expires_at': '2026-12-18T04:55:16.366132667Z',
  'token_type': 'Bearer',
  'user': {
    'id': '01a28773-6469-7c01-800d-0f1ed4c8f536',
    'name': 'Made Supervisor',
    'email': 'supervisor@kaossenja.test',
    'role': 'tenant_supervisor',
    'tenant_name': 'Kaos Senja',
  },
};

void main() {
  group('LoginResponseDto', () {
    test('Contract: login answer maps both tokens, expiry and the user', () {
      final dto = LoginResponseDto.fromJson(contractLoginData());

      expect(dto.accessToken, startsWith('eyJ'));
      expect(
        dto.refreshToken,
        '92631ad719872cb1278e486a02e5f8236ee2fde84188f8a820d074f0e9e7c9d2',
      );
      // Nanoseconds are cut to microseconds; the instant is kept in UTC.
      expect(dto.expiresAt, DateTime.utc(2026, 12, 18, 4, 55, 16, 366, 132));
      expect(dto.expiresAt!.isUtc, isTrue);
      expect(
        dto.toEntity(),
        const AuthUser(
          id: '01a28773-6469-7c01-800d-0f1ed4c8f536',
          name: 'Made Supervisor',
          email: 'supervisor@kaossenja.test',
          role: 'tenant_supervisor',
          tenantName: 'Kaos Senja',
        ),
      );
    });

    test('a missing expires_at gives a null expiry and still maps', () {
      final data = contractLoginData()..remove('expires_at');

      final dto = LoginResponseDto.fromJson(data);

      expect(dto.expiresAt, isNull);
      expect(dto.toEntity().name, 'Made Supervisor');
    });

    test('an unreadable expires_at gives a null expiry, not a throw', () {
      final data = contractLoginData()..['expires_at'] = 'besok';

      expect(LoginResponseDto.fromJson(data).expiresAt, isNull);
    });

    test('a null access_token throws FormatException', () {
      final data = contractLoginData()..['access_token'] = null;

      expect(
        () => LoginResponseDto.fromJson(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('a missing refresh_token throws FormatException', () {
      final data = contractLoginData()..remove('refresh_token');

      expect(
        () => LoginResponseDto.fromJson(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('a payload that is not an object throws FormatException', () {
      expect(
        () => LoginResponseDto.fromJson(null),
        throwsA(isA<FormatException>()),
      );
    });

    test('a missing user object throws FormatException', () {
      final data = contractLoginData()..remove('user');

      expect(
        () => LoginResponseDto.fromJson(data),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('AuthUserDto', () {
    test('a null email throws FormatException, never a default', () {
      final user = Map<String, Object?>.of(
        contractLoginData()['user']! as Map<String, Object?>,
      )..['email'] = null;

      expect(() => AuthUserDto.fromJson(user), throwsA(isA<FormatException>()));
    });

    test('a missing tenant_name throws FormatException', () {
      final user = Map<String, Object?>.of(
        contractLoginData()['user']! as Map<String, Object?>,
      )..remove('tenant_name');

      expect(() => AuthUserDto.fromJson(user), throwsA(isA<FormatException>()));
    });

    test('an empty tenant_name is kept (account without a tenant)', () {
      final user = Map<String, Object?>.of(
        contractLoginData()['user']! as Map<String, Object?>,
      )..['tenant_name'] = '';

      expect(AuthUserDto.fromJson(user).toEntity().tenantName, '');
    });

    test(
      'the /auth/me shape with tenant_id maps; the extra key is ignored',
      () {
        final me = {
          'id': '01a28773-6469-7c01-800d-0f1ed4c8f536',
          'name': 'Made Supervisor',
          'email': 'supervisor@kaossenja.test',
          'role': 'tenant_supervisor',
          'tenant_id': '01a28773-231a-7c05-b747-4c6d1c9706ba',
          'tenant_name': 'Kaos Senja',
        };

        final entity = AuthUserDto.fromJson(me).toEntity();

        expect(entity.tenantName, 'Kaos Senja');
        expect(entity.role, 'tenant_supervisor');
      },
    );
  });
}
