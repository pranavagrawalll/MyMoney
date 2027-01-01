import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/services/budget_alert_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Destination section for click-to-navigate notifications in the bell drawer.
enum AppNotificationTarget {
  overview,
  transactions,
  lending,
  safekeeping,
  groupSplitting,
  refunds,
  autopay,
  budgets,
  updates,
  general;

  static AppNotificationTarget fromString(String? raw) =>
      switch ((raw ?? '').trim().toLowerCase()) {
        'overview' || 'home' => AppNotificationTarget.overview,
        'transactions' => AppNotificationTarget.transactions,
        'lending' || 'borrowing' => AppNotificationTarget.lending,
        'safekeeping' => AppNotificationTarget.safekeeping,
        'group_splitting' ||
        'groupsplitting' ||
        'household' ||
        'groups' => AppNotificationTarget.groupSplitting,
        'refunds' || 'refund' => AppNotificationTarget.refunds,
        'autopay' => AppNotificationTarget.autopay,
        'budgets' || 'budget' => AppNotificationTarget.budgets,
        'updates' || 'update' => AppNotificationTarget.updates,
        _ => AppNotificationTarget.general,
      };

  String get storageValue => switch (this) {
    AppNotificationTarget.overview => 'overview',
    AppNotificationTarget.transactions => 'transactions',
    AppNotificationTarget.lending => 'lending',
    AppNotificationTarget.safekeeping => 'safekeeping',
    AppNotificationTarget.groupSplitting => 'group_splitting',
    AppNotificationTarget.refunds => 'refunds',
    AppNotificationTarget.autopay => 'autopay',
    AppNotificationTarget.budgets => 'budgets',
    AppNotificationTarget.updates => 'updates',
    AppNotificationTarget.general => 'general',
  };

  String get label => switch (this) {
    AppNotificationTarget.overview => 'Home',
    AppNotificationTarget.transactions => 'Transactions',
    AppNotificationTarget.lending => 'Lending & Borrowing',
    AppNotificationTarget.safekeeping => 'Safekeeping',
    AppNotificationTarget.groupSplitting => 'Group Splitting',
    AppNotificationTarget.refunds => 'Refunds',
    AppNotificationTarget.autopay => 'Autopay',
    AppNotificationTarget.budgets => 'Budgets',
    AppNotificationTarget.updates => 'Updates',
    AppNotificationTarget.general => 'General',
  };
}

class AppNotificationItem {
  final String id;
  final String title;
  final String message;
  final AppNotificationTarget target;
  final DateTime createdAt;
  final bool isRead;
  final String? actionType; // e.g. 'member_request' | 'member_rejected'
  final String? memberRequestId;
  final String? entryId;
  final String? sourceType; // 'lending' | 'safekeeping'

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.target,
    required this.createdAt,
    this.isRead = false,
    this.actionType,
    this.memberRequestId,
    this.entryId,
    this.sourceType,
  });

  AppNotificationItem copyWith({
    bool? isRead,
    String? actionType,
    String? title,
    String? message,
  }) => AppNotificationItem(
    id: id,
    title: title ?? this.title,
    message: message ?? this.message,
    target: target,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
    actionType: actionType ?? this.actionType,
    memberRequestId: memberRequestId,
    entryId: entryId,
    sourceType: sourceType,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'message': message,
    'target': target.storageValue,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
    if (actionType != null) 'actionType': actionType,
    if (memberRequestId != null) 'memberRequestId': memberRequestId,
    if (entryId != null) 'entryId': entryId,
    if (sourceType != null) 'sourceType': sourceType,
  };

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) =>
      AppNotificationItem(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        target: AppNotificationTarget.fromString(json['target']?.toString()),
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        isRead: json['isRead'] == true,
        actionType: json['actionType']?.toString(),
        memberRequestId: json['memberRequestId']?.toString(),
        entryId: json['entryId']?.toString(),
        sourceType: json['sourceType']?.toString(),
      );
}

/// Unified Notification Center powering the top-bar Bell icon AND phone/system
/// notifications via `flutter_local_notifications` with graceful fallback.
class AppNotificationService extends ChangeNotifier {
  AppNotificationService._();

  static final AppNotificationService instance = AppNotificationService._();
  static const String _prefKey = 'mymoney_app_notifications_v1';
  static const int _maxStored = 150;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  List<AppNotificationItem> _items = const [];
  String? _loadedAccountId;

  List<AppNotificationItem> get items => List.unmodifiable(_items);
  int get unreadCount => _items.where((i) => !i.isRead).length;

  String _storageKey(String? accountId) {
    if (accountId != null && accountId.isNotEmpty) {
      return '${_prefKey}_$accountId';
    }
    return AccountStorageService.instance.scopedPrefKey(_prefKey);
  }

  Future<void> load({String? accountId}) async {
    _loadedAccountId = accountId;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(accountId));
      if (raw == null || raw.trim().isEmpty) {
        _items = const [];
      } else {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _items = decoded
              .whereType<Map>()
              .map(
                (m) => AppNotificationItem.fromJson(
                  Map<String, dynamic>.from(m),
                ),
              )
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist({String? accountId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey(accountId ?? _loadedAccountId),
        jsonEncode(_items.map((n) => n.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Stores a notification in the Notification Center and optionally triggers a
  /// native phone/system notification (with graceful fallback on web/tests).
  Future<AppNotificationItem> push({
    required String title,
    required String message,
    required AppNotificationTarget target,
    String? id,
    String? actionType,
    String? memberRequestId,
    String? entryId,
    String? sourceType,
    bool triggerSystemNotification = true,
    String? accountId,
  }) async {
    final cleanId = (id != null && id.trim().isNotEmpty)
        ? id.trim()
        : 'ntf_${DateTime.now().microsecondsSinceEpoch}';
    final existingIdx = _items.indexWhere((e) => e.id == cleanId);
    final item = AppNotificationItem(
      id: cleanId,
      title: title.trim(),
      message: message.trim(),
      target: target,
      createdAt: DateTime.now(),
      isRead: false,
      actionType: actionType,
      memberRequestId: memberRequestId,
      entryId: entryId,
      sourceType: sourceType,
    );

    if (existingIdx >= 0) {
      final updated = List<AppNotificationItem>.from(_items);
      updated[existingIdx] = item;
      _items = updated;
    } else {
      _items = [item, ..._items.take(_maxStored - 1)];
    }
    notifyListeners();
    await _persist(accountId: accountId);

    if (triggerSystemNotification) {
      await _showSystemNotification(item);
    }
    return item;
  }

  Future<void> _showSystemNotification(AppNotificationItem item) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.macOS)) {
      return;
    }
    try {
      await BudgetAlertService.instance.initialize();
      const android = AndroidNotificationDetails(
        'mymoney_notification_center',
        'MyMoney Alerts & Requests',
        channelDescription:
            'In-app reminders, member connection requests, rejections, and account alerts.',
        importance: Importance.high,
        priority: Priority.high,
      );
      const darwin = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );
      await _localNotifications.show(
        id: item.id.hashCode & 0x7fffffff,
        title: item.title,
        body: item.message,
        notificationDetails: const NotificationDetails(
          android: android,
          iOS: darwin,
          macOS: darwin,
        ),
        payload: item.target.storageValue,
      );
    } catch (_) {
      // Safe fallback when plugin or permission is unavailable (e.g., tests).
    }
  }

  Future<void> markRead(String id, {String? accountId}) async {
    var changed = false;
    _items = _items.map((item) {
      if (item.id == id && !item.isRead) {
        changed = true;
        return item.copyWith(isRead: true);
      }
      return item;
    }).toList();
    if (!changed) return;
    notifyListeners();
    await _persist(accountId: accountId);
  }

  Future<void> resolveMemberRequestNotification({
    required String memberRequestId,
    required String newActionType,
    required String newTitle,
    required String newMessage,
    String? accountId,
  }) async {
    var changed = false;
    _items = _items.map((item) {
      if (item.memberRequestId == memberRequestId) {
        changed = true;
        return item.copyWith(
          isRead: true,
          actionType: newActionType,
          title: newTitle,
          message: newMessage,
        );
      }
      return item;
    }).toList();
    if (!changed) return;
    notifyListeners();
    await _persist(accountId: accountId);
  }

  Future<void> markAllRead({String? accountId}) async {
    if (_items.every((i) => i.isRead)) return;
    _items = _items.map((i) => i.copyWith(isRead: true)).toList();
    notifyListeners();
    await _persist(accountId: accountId);
  }

  Future<void> deleteNotification(String id, {String? accountId}) async {
    final before = _items.length;
    _items = _items.where((i) => i.id != id).toList();
    if (_items.length == before) return;
    notifyListeners();
    await _persist(accountId: accountId);
  }

  Future<void> clearAll({String? accountId}) async {
    if (_items.isEmpty) return;
    _items = const [];
    notifyListeners();
    await _persist(accountId: accountId);
  }

  @visibleForTesting
  void resetForTesting() {
    _items = const [];
    _loadedAccountId = null;
    notifyListeners();
  }
}
