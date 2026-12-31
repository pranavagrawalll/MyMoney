import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mymoney/models/lending_entry.dart';
import 'package:mymoney/repositories/lending_repository.dart';
import 'package:mymoney/services/budget_alert_service.dart';

class LendingDueAlert {
  final LendingEntry entry;
  final int daysRemaining;

  const LendingDueAlert({
    required this.entry,
    required this.daysRemaining,
  });

  bool get isOverdue => daysRemaining < 0;
}

/// Checks active Lent/Borrowed entries against each entry's custom
/// `reminderDaysBefore` threshold and triggers both in-app alerts and local
/// push notifications.
class LendingAlertService {
  LendingAlertService._();

  static final LendingAlertService instance = LendingAlertService._();

  final LendingRepository _repository = LendingRepository();
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  /// Checks active Lent/Borrowed entries for both due-date window alerts and
  /// periodic weekly reminders on open items without a due date (never on Web).
  Future<List<LendingDueAlert>> checkDueAlerts({
    DateTime? asOf,
    bool triggerSystemNotifications = true,
    bool includePeriodicNoDueDate = false,
  }) async {
    final now = asOf ?? DateTime.now();
    final entries = await _repository.getEntries(includeSettled: false);
    final alerts = <LendingDueAlert>[];

    for (final entry in entries) {
      final hasDueWindow = entry.isWithinReminderWindow(asOf: now);
      final ageDays = now.difference(entry.startDate).inDays;
      final isPeriodicDue =
          includePeriodicNoDueDate &&
          entry.dueDate == null &&
          ageDays >= 7 &&
          ageDays % 7 == 0;
      if (!hasDueWindow && !isPeriodicDue) continue;
      final days = entry.daysUntilDue(asOf: now) ?? 0;
      final alert = LendingDueAlert(entry: entry, daysRemaining: days);
      alerts.add(alert);

      final todayKey = now.toIso8601String().split('T').first;
      final dueKey = entry.dueDate?.toIso8601String().split('T').first ??
          'periodic_$todayKey';
      if (triggerSystemNotifications &&
          !kIsWeb &&
          dueKey.isNotEmpty &&
          entry.lastAlertForDate != dueKey) {
        await _repository.markAlertSent(entry.id, dueKey);
        await _showLocalNotification(alert);
      }
    }
    return alerts;
  }

  Future<void> _showLocalNotification(LendingDueAlert alert) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.macOS &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    try {
      await BudgetAlertService.instance.initialize();
      final e = alert.entry;
      final role = e.direction == LendingDirection.lent
          ? 'Receive from'
          : 'Pay to';
      final when = alert.daysRemaining < 0
          ? '${-alert.daysRemaining}d overdue'
          : alert.daysRemaining == 0
          ? 'due today'
          : 'due in ${alert.daysRemaining}d';
      const android = AndroidNotificationDetails(
        'mymoney_lending_alerts',
        'Lending & Borrowing Reminders',
        channelDescription:
            'Custom reminders before Lent / Borrowed due dates.',
        importance: Importance.high,
        priority: Priority.high,
      );
      const darwin = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );
      await _notifications.show(
        id: e.id.hashCode & 0x7fffffff,
        title: 'MyMoney: $role ${e.counterparty} ($when)',
        body:
            'Remaining balance: ₹${e.remainingBalance().toStringAsFixed(2)}',
        notificationDetails: const NotificationDetails(
          android: android,
          macOS: darwin,
          iOS: darwin,
        ),
      );
    } catch (_) {
      // Safe fallback when plugin is unavailable (e.g., unit tests).
    }
  }
}
