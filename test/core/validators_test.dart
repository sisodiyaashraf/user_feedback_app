import 'package:flutter_test/flutter_test.dart';
import 'package:user_feedback_app/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('validates name requirements', () {
      expect(Validators.validateName(''), isNotNull);
      expect(Validators.validateName('A'), isNotNull);
      expect(Validators.validateName('Alex'), isNull);
    });

    test('validates email format', () {
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail('alex@example.com'), isNull);
    });

    test('validates phone contact format (4-15 digits, any number)', () {
      expect(Validators.validateContact(''), isNotNull);
      expect(Validators.validateContact('123'), isNotNull);
      expect(Validators.validateContact('abc-1234'), isNotNull);
      expect(Validators.validateContact('1234'), isNull);
      expect(Validators.validateContact('0000000000'), isNull);
      expect(Validators.validateContact('1234567890'), isNull);
      expect(Validators.validateContact('+1 (555) 234-5678'), isNull);
      expect(Validators.validatePhoneNumber('1234567890123456'), isNotNull);
    });
  });
}
