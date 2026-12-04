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

    test('validates phone contact format', () {
      expect(Validators.validateContact(''), isNotNull);
      expect(Validators.validateContact('123'), isNotNull);
      expect(Validators.validateContact('abc-1234'), isNotNull);
      expect(Validators.validateContact('+1 (555) 234-5678'), isNull);
    });
  });
}
