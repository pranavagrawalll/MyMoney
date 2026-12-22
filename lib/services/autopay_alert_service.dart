import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/models/autopay_mandate.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/repositories/account_repository.dart';
import 'package:mymoney/repositories/autopay_repository.dart';
import 'package:mymoney/services/budget_alert_service.dart';

class UpcomingAutopayAlert {
  final AutopayMandate mandate;
  final int daysRemaining;
  final FinanceAccount? linkedAccount;

  const UpcomingAutopayAlert({
    required this.mandate,
    required this.daysRemaining,
    this.linkedAccount,
  });

  bool get isLowBalance =>
      linkedAccount != null && linkedAccount!.balance < mandate.amount;
}

class AutopayAlertService {
  AutopayAlertService._();

  static final AutopayAlertService instance = AutopayAlertService._();

  final AutopayRepository _autopays = AutopayRepository();
  final AccountRepository _accounts = AccountRepository();
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<List<UpcomingAutopayAlert>> checkDueAlerts({
    DateTime? asOf,
    bool triggerSystemNotifications = true,
  }) async {
    if (!AppRemoteConfig.instance.autopayRemindersEnabled) return const [];
    final now = asOf ?? DateTime.now();
    final mandates = await _autopays.getMandates();
    final accounts = await _accounts.getAccounts();
    final byId = {for (final a in accounts) a.id: a};

    final alerts = <UpcomingAutopayAlert>[];
    for (final m in mandates) {
      if (!m.isWithinAlertWindow(asOf: now)) continue;
      final days = m.daysUntilDebit(from: now);
      final linked = m.accountId == null ? null : byId[m.accountId!];
      final alert = UpcomingAutopayAlert(
        mandate: m,
        daysRemaining: days,
        linkedAccount: linked,
      );

      // Show once per billing cycle date
      if (m.lastAlertForDate != m.cycleKey) {
        await _autopays.markAlertSent(m.id, m.cycleKey);
        alerts.add(alert);
        if (triggerSystemNotifications) {
          await _showNotification(alert);
        }
      }
    }
    return alerts;
  }

  Future<void> _showNotification(UpcomingAutopayAlert alert) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.macOS)) {
      return;
    }
    try {
      await BudgetAlertService.instance.initialize();
      final m = alert.mandate;
      final acctLabel = alert.linkedAccount?.name ?? m.paymentMethod;
      final when = alert.daysRemaining == 0
          ? 'today'
          : alert.daysRemaining == 1
          ? 'tomorrow'
          : 'in ${alert.daysRemaining} days';
      final shortfallNote = alert.isLowBalance
          ? ' Current balance ₹${alert.linkedAccount!.balance.toStringAsFixed(0)} is short!'
          : '';
      const android = AndroidNotificationDetails(
        'mymoney_autopay_alerts',
        'Auto-Debit Alerts',
        channelDescription: 'Reminders to maintain minimum required balance before recurring debits.',
        importance: Importance.high,
        priority: Priority.high,
      );
      const darwin = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );
      await _notifications.show(
        id: m.id.hashCode & 0x7fffffff,
        title: 'MyMoney: Auto-debit $when',
        body:
            '${m.name} (₹${m.amount.toStringAsFixed(0)}) debits $when. Maintain at least ₹${m.amount.toStringAsFixed(0)} in $acctLabel.$shortfallNote',
        notificationDetails: const NotificationDetails(
          android: android,
          macOS: darwin,
        ),
      );
    } catch (e) {
      debugPrint('Autopay system notification skipped: $e');
    }
  }
}
