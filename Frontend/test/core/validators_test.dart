import 'package:flutter_test/flutter_test.dart';

import 'package:derma_care/core/utils/validators.dart';

void main() {
  group('Validators.password', () {
    test('requires more than eight characters', () {
      expect(
        Validators.password('Abc123!'),
        'Password must be more than 8 characters',
      );
    });

    test('requires a number', () {
      expect(
        Validators.password('longpassword!'),
        'Password must contain at least one number',
      );
    });

    test('requires a special character', () {
      expect(
        Validators.password('longpassword123'),
        'Password must contain at least one special character',
      );
    });

    test('accepts a long password with a number and special character', () {
      expect(Validators.password('longpass123!'), isNull);
    });
  });
}
