import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/services/app_notification_service.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Connection status for an optional linked MyMoney member on a Lending or
/// Safekeeping entry.
enum MemberLinkStatus {
  none,
  pending,
  accepted,
  declined;

  static MemberLinkStatus fromString(String? raw) =>
      switch ((raw ?? '').trim().toLowerCase()) {
        'pending' => MemberLinkStatus.pending,
        'accepted' || 'connected' => MemberLinkStatus.accepted,
        'declined' || 'rejected' => MemberLinkStatus.declined,
        _ => MemberLinkStatus.none,
      };

  String get label => switch (this) {
    MemberLinkStatus.none => 'Not linked',
    MemberLinkStatus.pending => 'Invite pending',
    MemberLinkStatus.accepted => 'Connected',
    MemberLinkStatus.declined => 'Rejected',
  };
}

/// A matching MyMoney user returned from database lookup (username / phone / email).
class MemberLookupCandidate {
  final String? userId;
  final String fullName;
  final String? username;
  final String? email;
  final String? phone;
  final bool isRemote;

  const MemberLookupCandidate({
    this.userId,
    required this.fullName,
    this.username,
    this.email,
    this.phone,
    this.isRemote = false,
  });

  String get preferredIdentifier {
    if (username != null && username!.trim().isNotEmpty) {
      return '@${username!.trim()}';
    }
    if (email != null && email!.trim().isNotEmpty) return email!.trim();
    if (phone != null && phone!.trim().isNotEmpty) return phone!.trim();
    return fullName;
  }

  String get subtitle {
    final parts = <String>[];
    if (username != null && username!.trim().isNotEmpty) {
      parts.add('@${username!.trim()}');
    }
    if (email != null && email!.trim().isNotEmpty) parts.add(email!.trim());
    if (phone != null && phone!.trim().isNotEmpty) parts.add(phone!.trim());
    return parts.join(' • ');
  }
}

class MemberConnectionRequest {
  final String id;
  final String sourceType; // 'lending' | 'safekeeping'
  final String entryId;
  final String requesterName;
  final String requesterIdentifier;
  final String targetName;
  final String targetIdentifier;
  final String? targetUserId;
  final String title;
  final String message;
  final MemberLinkStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isIncoming;

  const MemberConnectionRequest({
    required this.id,
    required this.sourceType,
    required this.entryId,
    required this.requesterName,
    required this.requesterIdentifier,
    required this.targetName,
    required this.targetIdentifier,
    this.targetUserId,
    required this.title,
    required this.message,
    this.status = MemberLinkStatus.pending,
    required this.createdAt,
    required this.updatedAt,
    this.isIncoming = false,
  });

  MemberConnectionRequest copyWith({
    MemberLinkStatus? status,
    DateTime? updatedAt,
  }) => MemberConnectionRequest(
    id: id,
    sourceType: sourceType,
    entryId: entryId,
    requesterName: requesterName,
    requesterIdentifier: requesterIdentifier,
    targetName: targetName,
    targetIdentifier: targetIdentifier,
    targetUserId: targetUserId,
    title: title,
    message: message,
    status: status ?? this.status,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isIncoming: isIncoming,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'sourceType': sourceType,
    'entryId': entryId,
    'requesterName': requesterName,
    'requesterIdentifier': requesterIdentifier,
    'targetName': targetName,
    'targetIdentifier': targetIdentifier,
    if (targetUserId != null) 'targetUserId': targetUserId,
    'title': title,
    'message': message,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'isIncoming': isIncoming,
  };

  factory MemberConnectionRequest.fromJson(Map<String, dynamic> json) =>
      MemberConnectionRequest(
        id: json['id']?.toString() ?? '',
        sourceType: json['sourceType']?.toString() ?? 'lending',
        entryId: json['entryId']?.toString() ?? '',
        requesterName: json['requesterName']?.toString() ?? 'You',
        requesterIdentifier: json['requesterIdentifier']?.toString() ?? '',
        targetName: json['targetName']?.toString() ?? '',
        targetIdentifier: json['targetIdentifier']?.toString() ?? '',
        targetUserId: json['targetUserId']?.toString(),
        title: json['title']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        status: MemberLinkStatus.fromString(json['status']?.toString()),
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        updatedAt:
            DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
            DateTime.now(),
        isIncoming: json['isIncoming'] == true,
      );
}

class MemberLinkNotification {
  final String id;
  final String sourceType; // 'lending' | 'safekeeping'
  final String entryId;
  final String memberName;
  final String memberIdentifier;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;

  const MemberLinkNotification({
    required this.id,
    required this.sourceType,
    required this.entryId,
    required this.memberName,
    required this.memberIdentifier,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'sourceType': sourceType,
    'entryId': entryId,
    'memberName': memberName,
    'memberIdentifier': memberIdentifier,
    'title': title,
    'message': message,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
  };

  factory MemberLinkNotification.fromJson(Map<String, dynamic> json) =>
      MemberLinkNotification(
        id: json['id']?.toString() ?? '',
        sourceType: json['sourceType']?.toString() ?? 'lending',
        entryId: json['entryId']?.toString() ?? '',
        memberName: json['memberName']?.toString() ?? '',
        memberIdentifier: json['memberIdentifier']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        isRead: json['isRead'] == true,
      );
}

/// Manages optional member lookup across the database (username/phone/email),
/// invite requests, accept-to-receive-reminders, and rejection notifications
/// back to the requester for Lending/Borrowing and Safekeeping entries.
class MemberLinkService extends ChangeNotifier {
  MemberLinkService._();

  static final MemberLinkService instance = MemberLinkService._();
  static const String _prefKey = 'mymoney_member_link_notifications_v1';
  static const String _requestsPrefKey = 'mymoney_member_connection_requests_v1';

  List<MemberLinkNotification> _notifications = const [];
  List<MemberConnectionRequest> _requests = const [];

  List<MemberLinkNotification> get notifications =>
      List.unmodifiable(_notifications);

  List<MemberConnectionRequest> get requests => List.unmodifiable(_requests);

  List<MemberConnectionRequest> get pendingIncomingRequests => _requests
      .where((r) => r.isIncoming && r.status == MemberLinkStatus.pending)
      .toList();

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  String _storageKey(String base, String? accountId) {
    if (accountId != null && accountId.isNotEmpty) {
      return '${base}_$accountId';
    }
    return AccountStorageService.instance.scopedPrefKey(base);
  }

  Future<void> load({String? accountId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(_prefKey, accountId));
      if (raw == null || raw.trim().isEmpty) {
        _notifications = const [];
      } else {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _notifications = decoded
              .whereType<Map>()
              .map(
                (m) => MemberLinkNotification.fromJson(
                  Map<String, dynamic>.from(m),
                ),
              )
              .toList();
        }
      }
      final rawReqs = prefs.getString(
        _storageKey(_requestsPrefKey, accountId),
      );
      if (rawReqs == null || rawReqs.trim().isEmpty) {
        _requests = const [];
      } else {
        final decodedReqs = jsonDecode(rawReqs);
        if (decodedReqs is List) {
          _requests = decodedReqs
              .whereType<Map>()
              .map(
                (m) => MemberConnectionRequest.fromJson(
                  Map<String, dynamic>.from(m),
                ),
              )
              .toList();
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist({String? accountId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey(_prefKey, accountId),
      jsonEncode(_notifications.map((n) => n.toJson()).toList()),
    );
    await prefs.setString(
      _storageKey(_requestsPrefKey, accountId),
      jsonEncode(_requests.map((r) => r.toJson()).toList()),
    );
  }

  /// Looks up matching MyMoney users across local accounts and Supabase
  /// directory RPC by username, phone number, email ID, or full name.
  Future<List<MemberLookupCandidate>> searchUsers(
    String query, {
    List<UserAccount> localAccounts = const [],
    String? excludeAccountId,
  }) async {
    final clean = query.trim().replaceFirst(RegExp(r'^@+'), '');
    if (clean.length < 2) return const [];

    final byKey = <String, MemberLookupCandidate>{};

    // 1. Local registered account lookup (works completely offline too).
    final localMatches = FuzzySearch.filterAndRank<UserAccount>(
      query: clean,
      items: localAccounts.where((a) => a.id != excludeAccountId),
      fieldsOf: (a) => [
        a.username,
        a.fullName,
        a.email,
        a.phoneNumber ?? '',
      ],
    );
    for (final a in localMatches.take(8)) {
      final candidate = MemberLookupCandidate(
        userId: a.id,
        fullName: a.fullName.trim().isEmpty ? a.username : a.fullName.trim(),
        username: a.username,
        email: a.email,
        phone: a.phoneNumber,
        isRemote: false,
      );
      final k = candidate.preferredIdentifier.toLowerCase();
      byKey[k] = candidate;
    }

    // 2. Remote Supabase user directory lookup (if initialized & signed in).
    try {
      final client = _trySupabaseClient();
      if (client != null && client.auth.currentUser != null) {
        final rows = await client.rpc(
          'search_mymoney_users',
          params: {'p_query': clean},
        );
        if (rows is List) {
          for (final item in rows.whereType<Map>()) {
            final row = Map<String, dynamic>.from(item);
            final id = row['user_id']?.toString() ?? row['id']?.toString();
            if (id != null && id == client.auth.currentUser!.id) continue;
            final candidate = MemberLookupCandidate(
              userId: id,
              fullName:
                  row['full_name']?.toString().trim().isNotEmpty == true
                  ? row['full_name'].toString().trim()
                  : (row['username']?.toString() ?? 'MyMoney User'),
              username: row['username']?.toString(),
              email: row['email']?.toString(),
              phone: row['phone_number']?.toString() ?? row['phone']?.toString(),
              isRemote: true,
            );
            final k = candidate.preferredIdentifier.toLowerCase();
            byKey.putIfAbsent(k, () => candidate);
          }
        }
      }
    } catch (_) {
      // Graceful offline/unconfigured fallback; local results remain usable.
    }

    return byKey.values.take(10).toList();
  }

  SupabaseClient? _trySupabaseClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Sends an invite connection request for a Lending/Safekeeping entry,
  /// mirrors it to Supabase when signed in, and logs it in the Notification
  /// Center + phone/system notifications.
  Future<MemberConnectionRequest?> sendInviteRequest({
    required String sourceType,
    required String entryId,
    required String targetName,
    required String targetIdentifier,
    String? targetUserId,
    String requesterName = 'You',
    String requesterIdentifier = '',
    required String title,
    required String message,
    bool isIncoming = false,
    String? accountId,
  }) async {
    final cleanId = targetIdentifier.trim();
    if (cleanId.isEmpty) return null;
    final now = DateTime.now();
    final req = MemberConnectionRequest(
      id: 'mcr_${now.microsecondsSinceEpoch}',
      sourceType: sourceType,
      entryId: entryId,
      requesterName: requesterName,
      requesterIdentifier: requesterIdentifier,
      targetName: targetName.trim().isEmpty ? cleanId : targetName.trim(),
      targetIdentifier: cleanId,
      targetUserId: targetUserId,
      title: title,
      message: message,
      status: MemberLinkStatus.pending,
      createdAt: now,
      updatedAt: now,
      isIncoming: isIncoming,
    );
    _requests = [req, ..._requests.take(99)];
    notifyListeners();
    await _persist(accountId: accountId);

    // Best-effort Supabase sync for remote invite delivery.
    try {
      final client = _trySupabaseClient();
      final uid = client?.auth.currentUser?.id;
      if (client != null && uid != null) {
        await client.from('member_link_notifications').insert({
          'id': req.id,
          'source_type': sourceType,
          'entry_id': entryId,
          'from_user_id': uid,
          if (targetUserId != null && targetUserId.isNotEmpty)
            'target_user_id': targetUserId,
          'target_identifier': cleanId,
          'member_name': req.targetName,
          'title': title,
          'message': message,
          'status': 'pending',
        });
      }
    } catch (_) {}

    await sendMemberNotification(
      sourceType: sourceType,
      entryId: entryId,
      memberName: req.targetName,
      memberIdentifier: cleanId,
      title: title,
      message: message,
      actionType: isIncoming ? 'member_request' : 'member_invite_sent',
      memberRequestId: req.id,
      accountId: accountId,
    );
    return req;
  }

  /// Accepts a pending member connection request so reminders/updates go to
  /// both members going forward.
  Future<MemberConnectionRequest?> acceptRequest(
    String requestId, {
    String? responderName,
    String? accountId,
  }) async {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return null;
    final updated = _requests[idx].copyWith(
      status: MemberLinkStatus.accepted,
      updatedAt: DateTime.now(),
    );
    final next = List<MemberConnectionRequest>.from(_requests);
    next[idx] = updated;
    _requests = next;
    notifyListeners();
    await _persist(accountId: accountId);

    try {
      final client = _trySupabaseClient();
      if (client != null && client.auth.currentUser != null) {
        await client
            .from('member_link_notifications')
            .update({'status': 'accepted'})
            .eq('id', requestId);
      }
    } catch (_) {}

    final who = (responderName != null && responderName.trim().isNotEmpty)
        ? responderName.trim()
        : updated.targetName;
    final target = updated.sourceType == 'safekeeping'
        ? AppNotificationTarget.safekeeping
        : AppNotificationTarget.lending;
    await AppNotificationService.instance.resolveMemberRequestNotification(
      memberRequestId: requestId,
      newActionType: 'member_accepted',
      newTitle: 'Connection accepted: $who',
      newMessage:
          'You are now linked for ${updated.sourceType}. Reminders & updates will be shared.',
      accountId: accountId,
    );
    await AppNotificationService.instance.push(
      title: 'Request accepted by $who',
      message:
          'Linked reminders & updates are now active for this ${updated.sourceType} entry.',
      target: target,
      entryId: updated.entryId,
      sourceType: updated.sourceType,
      accountId: accountId,
    );
    return updated;
  }

  /// Rejects a pending member connection request and sends a rejection
  /// notification back to the requester informing them of the decline.
  Future<MemberConnectionRequest?> rejectRequest(
    String requestId, {
    String? responderName,
    String? accountId,
  }) async {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return null;
    final updated = _requests[idx].copyWith(
      status: MemberLinkStatus.declined,
      updatedAt: DateTime.now(),
    );
    final next = List<MemberConnectionRequest>.from(_requests);
    next[idx] = updated;
    _requests = next;
    notifyListeners();
    await _persist(accountId: accountId);

    final who = (responderName != null && responderName.trim().isNotEmpty)
        ? responderName.trim()
        : updated.targetName;
    final target = updated.sourceType == 'safekeeping'
        ? AppNotificationTarget.safekeeping
        : AppNotificationTarget.lending;
    final rejectionTitle = 'Request rejected by $who';
    final rejectionMessage =
        '$who rejected your ${updated.sourceType} member connection request (${updated.targetIdentifier}). Reminders will remain private to you.';

    // Notify requester via Supabase mirror when online.
    try {
      final client = _trySupabaseClient();
      if (client != null && client.auth.currentUser != null) {
        await client
            .from('member_link_notifications')
            .update({
              'status': 'declined',
              'title': rejectionTitle,
              'message': rejectionMessage,
            })
            .eq('id', requestId);
      }
    } catch (_) {}

    await AppNotificationService.instance.resolveMemberRequestNotification(
      memberRequestId: requestId,
      newActionType: 'member_rejected',
      newTitle: rejectionTitle,
      newMessage: rejectionMessage,
      accountId: accountId,
    );
    await AppNotificationService.instance.push(
      title: rejectionTitle,
      message: rejectionMessage,
      target: target,
      actionType: 'member_rejected',
      entryId: updated.entryId,
      sourceType: updated.sourceType,
      accountId: accountId,
    );
    return updated;
  }

  /// Records an optional member invite / in-app reminder notification.
  /// Mirrors into the top-bar Notification Center + phone notifications.
  /// No-op if [memberIdentifier] is empty.
  Future<MemberLinkNotification?> sendMemberNotification({
    required String sourceType,
    required String entryId,
    required String memberName,
    required String memberIdentifier,
    required String title,
    required String message,
    String? actionType,
    String? memberRequestId,
    String? accountId,
  }) async {
    final cleanId = memberIdentifier.trim();
    if (cleanId.isEmpty) return null;
    final note = MemberLinkNotification(
      id: 'mln_${DateTime.now().microsecondsSinceEpoch}',
      sourceType: sourceType,
      entryId: entryId,
      memberName: memberName.trim().isEmpty ? cleanId : memberName.trim(),
      memberIdentifier: cleanId,
      title: title,
      message: message,
      createdAt: DateTime.now(),
    );
    _notifications = [note, ..._notifications.take(99)];
    notifyListeners();
    await _persist(accountId: accountId);

    await AppNotificationService.instance.push(
      id: note.id,
      title: title,
      message: message,
      target: sourceType == 'safekeeping'
          ? AppNotificationTarget.safekeeping
          : AppNotificationTarget.lending,
      actionType: actionType,
      memberRequestId: memberRequestId,
      entryId: entryId,
      sourceType: sourceType,
      accountId: accountId,
    );
    return note;
  }

  Future<void> markAllRead({String? accountId}) async {
    _notifications = _notifications
        .map(
          (n) => MemberLinkNotification(
            id: n.id,
            sourceType: n.sourceType,
            entryId: n.entryId,
            memberName: n.memberName,
            memberIdentifier: n.memberIdentifier,
            title: n.title,
            message: n.message,
            createdAt: n.createdAt,
            isRead: true,
          ),
        )
        .toList();
    notifyListeners();
    await _persist(accountId: accountId);
  }

  @visibleForTesting
  void resetForTesting() {
    _notifications = const [];
    _requests = const [];
    notifyListeners();
  }
}
