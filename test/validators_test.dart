import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty input', () {
      expect(Validators.email(''), isNotNull);
    });
    test('rejects an address without a domain', () {
      expect(Validators.email('traveller@'), isNotNull);
    });
    test('accepts a normal address', () {
      expect(Validators.email('traveller@example.com'), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('rejects passwords shorter than 8 characters', () {
      expect(Validators.newPassword('abc12'), isNotNull);
    });
    test('rejects passwords without a number', () {
      expect(Validators.newPassword('abcdefgh'), isNotNull);
    });
    test('accepts letters and numbers of length 8+', () {
      expect(Validators.newPassword('ella2026'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejects a mismatch', () {
      expect(Validators.confirmPassword('ella2026', 'ella2027'), isNotNull);
    });
    test('accepts a match', () {
      expect(Validators.confirmPassword('ella2026', 'ella2026'), isNull);
    });
  });

  group('Validators.name', () {
    test('rejects a single character', () {
      expect(Validators.name('A'), isNotNull);
    });
    test('accepts a normal name', () {
      expect(Validators.name('Kamal Perera'), isNull);
    });
  });

  group('Validators.amount', () {
    test('rejects empty, text and negative-looking input', () {
      expect(Validators.amount(''), isNotNull);
      expect(Validators.amount('abc'), isNotNull);
      expect(Validators.amount('-50'), isNotNull);
    });
    test('rejects more than two decimal places', () {
      expect(Validators.amount('10.123'), isNotNull);
    });
    test('respects minimum and maximum', () {
      expect(Validators.amount('500', min: 1000), isNotNull);
      expect(Validators.amount('20000000', max: 10000000), isNotNull);
    });
    test('accepts commas and decimals', () {
      expect(Validators.amount('12,500.50'), isNull);
      expect(Validators.parseAmount('12,500.50'), 12500.5);
    });
  });

  group('Validators.requiredText and wholeNumber', () {
    test('trip names need 3-60 characters', () {
      expect(Validators.requiredText('ab', fieldName: 'a name', min: 3),
          isNotNull);
      expect(Validators.requiredText('Ella trip', fieldName: 'a name', min: 3),
          isNull);
    });
    test('travellers must be a whole number in range', () {
      expect(Validators.wholeNumber('0', min: 1, max: 20), isNotNull);
      expect(Validators.wholeNumber('2.5', min: 1, max: 20), isNotNull);
      expect(Validators.wholeNumber('4', min: 1, max: 20), isNull);
    });
  });
}
