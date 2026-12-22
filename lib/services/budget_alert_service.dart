import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/repositories/budget_repository.dart';

class BudgetAlert {
  final String budgetId;
  final String budgetName;
  final int threshold;
  final double spent;
  final double limit;

  const BudgetAlert({
    required this.budgetId,
    required this.budgetName,
    required this.threshold,
    required this.spent,
    required this.limit,
  });

  bool get isExceeded => threshold >= 100;

  double get remaining => limit - spent;
}

class BudgetAlertService {
  BudgetAlertService._();

  static final BudgetAlertService instance = BudgetAlertService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  final BudgetRepository _budgets = BudgetRepository();

  Future<void>? _initializing;

  bool _notificationsAvailable = false;

  VoidCallback? onNotificationTap;

  // Safely initialize notifications.
  // Budget calculations must continue even if the notification plugin
  // is unavailable, such as during widget tests.
  Future<void> initialize() {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.macOS)) {
      _notificationsAvailable = false;
      return Future<void>.value();
    }

    return _initializing ??= _initializeSafely();
  }

  Future<void> _initializeSafely() async {
    try {
      await _initialize();
      _notificationsAvailable = true;
    } catch (error) {
      _notificationsAvailable = false;

      // Do not allow notification initialization errors
      // to interrupt app startup or budget calculations.
      debugPrint('Budget system notifications disabled: $error');
    }
  }

  Future<void> _initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      macOS: darwinSettings,
    );

    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (_) {
        onNotificationTap?.call();
      },
    );

    // Android notification permission.
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
    // macOS notification permission.
    else if (defaultTargetPlatform == TargetPlatform.macOS) {
      await _notifications
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }

    final launchDetails = await _notifications
        .getNotificationAppLaunchDetails();

    if (launchDetails?.didNotificationLaunchApp == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onNotificationTap?.call();
      });
    }
  }

  // Check active budgets and generate 80% / 100% alerts.
  Future<List<BudgetAlert>> checkAndNotify() async {
    if (!AppRemoteConfig.instance.budgetPlannerEnabled) return const [];
    await initialize();

    final prefs = await SharedPreferences.getInstance();
    final budgets = await _budgets.getBudgets();

    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final alerts = <BudgetAlert>[];

    for (final budget in budgets) {
      final start = DateTime(
        budget.startDate.year,
        budget.startDate.month,
        budget.startDate.day,
      );

      final end = DateTime(
        budget.endDate.year,
        budget.endDate.month,
        budget.endDate.day,
      );

      // Ignore inactive, expired or invalid budgets.
      if (today.isBefore(start) || today.isAfter(end) || budget.amount <= 0) {
        continue;
      }

      final percent = (budget.spent / budget.amount) * 100;

      for (final threshold in const [80, 100]) {
        if (percent < threshold) {
          continue;
        }

        final key = _alertKey(budget, threshold);

        // Prevent repeated notifications for the same budget period.
        if (prefs.getBool(key) == true) {
          continue;
        }

        // Save alert status before displaying it.
        await prefs.setBool(key, true);

        final alert = BudgetAlert(
          budgetId: budget.id,
          budgetName: budget.name,
          threshold: threshold,
          spent: budget.spent,
          limit: budget.amount,
        );

        alerts.add(alert);

        // System notifications are optional.
        // In-app alerts can still use the returned alerts list.
        if (_notificationsAvailable) {
          await _showSystemNotification(alert);
        }
      }
    }

    return alerts;
  }

  // Unique key for each budget and budget period.
  String _alertKey(BudgetRecord budget, int threshold) {
    final category = budget.categoryName ?? 'overall';

    return 'mymoney_budget_alert_${budget.id}_'
        '${budget.startDate.year}-'
        '${budget.startDate.month}-'
        '${budget.startDate.day}_'
        '${budget.endDate.year}-'
        '${budget.endDate.month}-'
        '${budget.endDate.day}_'
        '${budget.amount}_'
        '${category}_'
        '$threshold';
  }

  // Display operating-system notification.
  Future<void> _showSystemNotification(BudgetAlert alert) async {
    final isExceeded = alert.isExceeded;

    final title = isExceeded
        ? 'MyMoney: Budget limit exceeded'
        : 'MyMoney: 80% budget warning';

    final body = isExceeded
        ? '${alert.budgetName}: spent '
              '₹${alert.spent.toStringAsFixed(0)} '
              'of ₹${alert.limit.toStringAsFixed(0)}.'
        : '${alert.budgetName}: '
              '₹${alert.spent.toStringAsFixed(0)} '
              'of ₹${alert.limit.toStringAsFixed(0)} used. '
              '20% or less remains.';

    const android = AndroidNotificationDetails(
      'mymoney_budget_alerts',
      'Budget alerts',
      channelDescription:
          'Warnings when a MyMoney budget reaches 80% or exceeds 100%.',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.status,
      playSound: true,
      enableVibration: true,
    );

    const darwin = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.active,
    );

    const details = NotificationDetails(android: android, macOS: darwin);

    try {
      await _notifications.show(
        id: _notificationId(alert),
        title: title,
        body: body,
        notificationDetails: details,
        payload: 'budget:${alert.budgetId}',
      );
    } catch (error) {
      // A system notification failure must not stop in-app alerts.
      debugPrint('Could not show budget notification: $error');
    }
  }

  // Generate a stable notification ID.
  int _notificationId(BudgetAlert alert) {
    final seed = '${alert.budgetId}:${alert.threshold}';

    var hash = 0;

    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }

    return hash;
  }
}
