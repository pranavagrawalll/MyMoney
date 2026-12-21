import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/auth/models/age_calculator.dart';
import 'package:mymoney/features/auth/models/user_account.dart';

void main() {
  group('calculateAge', () {
    final today = DateTime(2026, 12, 22);

    test('counts a birthday that has already occurred this year', () {
      expect(calculateAge(DateTime(2000, 12, 21), asOf: today), 26);
    });

    test('counts a birthday occurring today', () {
      expect(calculateAge(DateTime(2000, 12, 22), asOf: today), 26);
    });

    test('does not count a birthday that is still upcoming', () {
      expect(calculateAge(DateTime(2000, 12, 23), asOf: today), 25);
    });

    test('treats a leap-day birthday as March 1 in non-leap years', () {
      expect(
        calculateAge(DateTime(2000, 2, 29), asOf: DateTime(2026, 2, 28)),
        25,
      );
      expect(
        calculateAge(DateTime(2000, 2, 29), asOf: DateTime(2026, 3, 1)),
        26,
      );
    });

    test('does not calculate an age for a missing or future birth date', () {
      expect(calculateAge(null, asOf: today), isNull);
      expect(calculateAge(DateTime(2026, 12, 23), asOf: today), isNull);
    });

    test('persists the DOB-derived age and ignores a legacy stored age', () {
      final dateOfBirth = DateTime(2000, 1, 1);
      final now = DateTime.now();
      final account = UserAccount.fromMap({
        'id': 'age-test',
        'username': 'age-test',
        'fullName': 'Age Test',
        'age': 99,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'occupation': 'Tester',
        'email': 'age@example.com',
        'passwordHash': '',
        'passwordSalt': '',
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      });

      expect(account.age, calculateAge(dateOfBirth));
      expect(account.toMap()['age'], calculateAge(dateOfBirth));

      final withoutDateOfBirth = UserAccount.fromMap({
        'id': 'legacy-age-test',
        'username': 'legacy-age-test',
        'fullName': 'Legacy Age Test',
        'age': 99,
        'occupation': 'Tester',
        'email': 'legacy@example.com',
        'passwordHash': '',
        'passwordSalt': '',
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      });
      expect(withoutDateOfBirth.age, isNull);
      expect(withoutDateOfBirth.toMap()['age'], isNull);
    });
  });
}
