import 'package:flutter_test/flutter_test.dart';
import 'package:my_project/services/validators.dart';

void main() {
  group('email', () {
    test('rejects empty and malformed', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('ana'), isNotNull);
      expect(Validators.email('ana@x'), isNotNull);
      expect(Validators.email('a na@x.si'), isNotNull);
    });
    test('accepts valid, ignoring surrounding spaces', () {
      expect(Validators.email('ana@uni.si'), isNull);
      expect(Validators.email('  ana@uni.si '), isNull);
    });
  });

  group('password', () {
    test('requires at least 6 characters', () {
      expect(Validators.password(null), isNotNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });

  group('fullName', () {
    test('requires non-blank text', () {
      expect(Validators.fullName(''), isNotNull);
      expect(Validators.fullName('   '), isNotNull);
      expect(Validators.fullName('Ana Novak'), isNull);
    });
  });

  group('phone', () {
    test('accepts digits with optional leading +, spaces allowed', () {
      expect(Validators.phone('+386 40 123 456'), isNull);
      expect(Validators.phone('040123456'), isNull);
    });
    test('rejects empty, letters, dashes and misplaced +', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('040-123-456'), isNotNull);
      expect(Validators.phone('call me'), isNotNull);
      expect(Validators.phone('40+123456'), isNotNull);
    });
    test('normalizePhone strips spaces', () {
      expect(Validators.normalizePhone(' +386 40 123 456 '), '+38640123456');
    });
  });

  group('ratePerKm', () {
    test('accepts 0.00 to 1.00 with dot or comma', () {
      expect(Validators.ratePerKm('0.10'), isNull);
      expect(Validators.ratePerKm('0,15'), isNull);
      expect(Validators.ratePerKm('0'), isNull);
      expect(Validators.ratePerKm('1.00'), isNull);
    });
    test('rejects empty, negative, too large and too precise values', () {
      expect(Validators.ratePerKm(''), isNotNull);
      expect(Validators.ratePerKm('-0.1'), isNotNull);
      expect(Validators.ratePerKm('1.01'), isNotNull);
      expect(Validators.ratePerKm('0.105'), isNotNull);
      expect(Validators.ratePerKm('abc'), isNotNull);
    });
    test('parseRate handles a comma', () {
      expect(Validators.parseRate(' 0,25 '), 0.25);
    });
  });

  group('departure', () {
    final now = DateTime(2030, 1, 1, 8);
    test('requires a value in the future', () {
      expect(Validators.departure(null, now), isNotNull);
      expect(Validators.departure(now, now), isNotNull);
      expect(
        Validators.departure(now.subtract(const Duration(minutes: 1)), now),
        isNotNull,
      );
      expect(
        Validators.departure(now.add(const Duration(minutes: 1)), now),
        isNull,
      );
    });
  });
}
