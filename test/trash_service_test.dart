import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mymoney/services/trash_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Default retention period is 7 days', () async {
    final service = TrashService.instance;

    expect(await service.getRetentionDays(), 7);
  });

  test('Accepts all supported retention periods', () async {
    final service = TrashService.instance;

    for (final days in [3, 7, 21, 30]) {
      await service.setRetentionDays(days);

      expect(await service.getRetentionDays(), days);
    }
  });

  test('Rejects unsupported retention periods', () async {
    final service = TrashService.instance;

    expect(() => service.setRetentionDays(14), throwsArgumentError);
  });

  test('Calculates expiry date correctly', () async {
    final service = TrashService.instance;

    await service.setRetentionDays(7);

    final deletedAt = DateTime(2026, 1, 1);
    final expiry = await service.getExpiryDate(deletedAt.toIso8601String());

    expect(expiry, DateTime(2026, 1, 8));
  });

  test('Detects expired items', () async {
    final service = TrashService.instance;

    await service.setRetentionDays(3);

    final oldDeletionDate = DateTime.now().subtract(const Duration(days: 5));

    expect(await service.hasExpired(oldDeletionDate.toIso8601String()), true);
  });
}
