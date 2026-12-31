import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/services/input_sanitizer.dart';
import 'package:mymoney/utils/fuzzy_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplitContactCandidate {
  final String name;
  final String? username;
  final String? email;
  final String? phone;
  final bool isRegistered;

  const SplitContactCandidate({
    required this.name,
    this.username,
    this.email,
    this.phone,
    this.isRegistered = false,
  });

  String get preferredIdentifier =>
      (username != null && username!.isNotEmpty)
      ? '@$username'
      : (email != null && email!.isNotEmpty)
      ? email!
      : (phone ?? name);
}

/// Manages Splitwise-style Group Splitting social features:
/// - Unique per-account QR code payload generation
/// - Contact discovery (mobile/native only — never prompts on Web)
/// - Fuzzy search tolerating up to 2 typos across username, email, phone, name
/// - Friend / Group Accept & Decline request queue
class GroupSplittingService extends ChangeNotifier {
  GroupSplittingService._();

  static final GroupSplittingService instance = GroupSplittingService._();
  static const String _requestsPrefKey = 'mymoney_group_requests_v1';
  static const MethodChannel _permissionsChannel =
      MethodChannel('mymoney/permissions');

  List<GroupInviteRequest> _requests = [];

  List<GroupInviteRequest> get requests => List.unmodifiable(_requests);
  List<GroupInviteRequest> get pendingRequests =>
      _requests.where((r) => r.isPending).toList();

  String get _scopedRequestsKey =>
      AccountStorageService.instance.scopedPrefKey(_requestsPrefKey);

  /// Generates a unique, safe deep-link QR payload for [account].
  static String buildAccountQrPayload(UserAccount account) {
    final uri = Uri(
      scheme: 'mymoney',
      host: 'friend',
      queryParameters: {
        'id': account.id,
        'u': InputSanitizer.sanitizeDisplayText(account.username, maxLength: 48),
        'n': InputSanitizer.sanitizeDisplayText(account.fullName, maxLength: 60),
      },
    );
    return uri.toString();
  }

  /// Parses a scanned `mymoney://friend?...` QR payload cleanly.
  static ({String id, String username, String name})? parseAccountQrPayload(
    String raw,
  ) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null ||
        uri.scheme.toLowerCase() != 'mymoney' ||
        uri.host.toLowerCase() != 'friend') {
      return null;
    }
    final id = uri.queryParameters['id']?.trim() ?? '';
    final username = uri.queryParameters['u']?.trim() ?? '';
    final name = uri.queryParameters['n']?.trim() ?? username;
    if (id.isEmpty && username.isEmpty) return null;
    return (id: id, username: username, name: name);
  }

  /// Generates a unique, scannable deep-link QR payload for joining a [group].
  static String buildGroupQrPayload(
    HouseholdGroup group, {
    String invitedBy = '',
  }) {
    final params = <String, String>{
      'id': group.id,
      'n': InputSanitizer.sanitizeDisplayText(group.name, maxLength: 60),
      if (group.monthlyBudget > 0)
        'b': group.monthlyBudget.toStringAsFixed(0),
      if (invitedBy.trim().isNotEmpty)
        'by': InputSanitizer.sanitizeDisplayText(invitedBy, maxLength: 48),
    };
    return Uri(
      scheme: 'mymoney',
      host: 'group',
      queryParameters: params,
    ).toString();
  }

  /// Parses a scanned `mymoney://group?...` QR payload cleanly.
  static ({String id, String name, double monthlyBudget, String invitedBy})?
  parseGroupQrPayload(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null ||
        uri.scheme.toLowerCase() != 'mymoney' ||
        uri.host.toLowerCase() != 'group') {
      return null;
    }
    final id = uri.queryParameters['id']?.trim() ?? '';
    final name = uri.queryParameters['n']?.trim() ?? '';
    if (id.isEmpty || name.isEmpty) return null;
    final budgetRaw = double.tryParse(uri.queryParameters['b'] ?? '');
    final budget =
        budgetRaw != null && budgetRaw.isFinite && budgetRaw > 0
            ? budgetRaw
            : 0.0;
    final invitedBy = uri.queryParameters['by']?.trim() ?? '';
    return (
      id: id,
      name: InputSanitizer.sanitizeDisplayText(name, maxLength: 60),
      monthlyBudget: budget,
      invitedBy: invitedBy,
    );
  }

  /// Invokes the native camera QR scanner if available on mobile platforms.
  /// Returns `null` when unavailable, cancelled, or on desktop/web so callers
  /// gracefully fall back to pasting a QR link/code.
  Future<String?> tryScanNativeQrCode() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return null;
    }
    try {
      final scanned = await _permissionsChannel.invokeMethod<String>('scanQr');
      final trimmed = scanned?.trim();
      return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
    } catch (_) {
      return null;
    }
  }

  /// Requests native Contacts permission and reads contacts only on mobile
  /// platforms. Always returns an empty list on Web without prompting.
  Future<({bool allowed, List<SplitContactCandidate> contacts})>
  loadDeviceContactsIfSupported({
    List<UserAccount> knownRegisteredAccounts = const [],
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return (allowed: false, contacts: const <SplitContactCandidate>[]);
    }
    try {
      final granted =
          await _permissionsChannel.invokeMethod<bool>(
            'request',
            {'permission': 'contacts'},
          ) ??
          false;
      if (!granted) {
        return (allowed: false, contacts: const <SplitContactCandidate>[]);
      }
      final raw = await _permissionsChannel.invokeListMethod<dynamic>(
        'readContacts',
      );
      if (raw == null) {
        return (allowed: true, contacts: const <SplitContactCandidate>[]);
      }
      final registeredByEmail = {
        for (final a in knownRegisteredAccounts) a.email.toLowerCase(): a,
      };
      final registeredByPhone = {
        for (final a in knownRegisteredAccounts)
          if (a.phoneNumber != null && a.phoneNumber!.isNotEmpty)
            a.phoneNumber!.replaceAll(RegExp(r'\D'), ''): a,
      };
      final results = <SplitContactCandidate>[];
      for (final item in raw) {
        if (item is! Map) continue;
        final name = item['name']?.toString().trim() ?? '';
        final phone = item['phone']?.toString().trim();
        final email = item['email']?.toString().trim();
        final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
        final matchedUser =
            (email != null ? registeredByEmail[email.toLowerCase()] : null) ??
            (digits.isNotEmpty ? registeredByPhone[digits] : null);
        results.add(
          SplitContactCandidate(
            name: name.isNotEmpty ? name : (matchedUser?.fullName ?? 'Contact'),
            username: matchedUser?.username,
            email: email ?? matchedUser?.email,
            phone: phone ?? matchedUser?.phoneNumber,
            isRegistered: matchedUser != null,
          ),
        );
      }
      return (allowed: true, contacts: results);
    } catch (_) {
      return (allowed: false, contacts: const <SplitContactCandidate>[]);
    }
  }

  /// Fuzzy search across contacts tolerating up to 2 typos (username/email/phone/name).
  List<SplitContactCandidate> fuzzySearchContacts(
    String query,
    List<SplitContactCandidate> contacts,
  ) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return contacts;
    return FuzzySearch.filterAndRank<SplitContactCandidate>(
      query: trimmed,
      items: contacts,
      fieldsOf: (c) => [
        c.name,
        c.username ?? '',
        c.email ?? '',
        c.phone ?? '',
      ],
    );
  }

  Future<void> loadRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scopedRequestsKey);
    final loaded = <GroupInviteRequest>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final item in decoded.whereType<Map>()) {
          loaded.add(
            GroupInviteRequest.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      } catch (_) {}
    }
    _requests = loaded;
    notifyListeners();
  }

  Future<GroupInviteRequest> sendRequest({
    required String groupId,
    required String groupName,
    required String fromIdentifier,
    required String targetIdentifier,
  }) async {
    final cleanTarget = InputSanitizer.sanitizeDisplayText(
      targetIdentifier,
      maxLength: 80,
    );
    if (cleanTarget.isEmpty) {
      throw ArgumentError('Enter a username, email, or phone number.');
    }
    final req = GroupInviteRequest(
      id: 'greq_${DateTime.now().microsecondsSinceEpoch}',
      groupId: groupId,
      groupName: groupName,
      fromIdentifier: fromIdentifier,
      targetIdentifier: cleanTarget,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    _requests = [req, ..._requests];
    await _persistRequests();
    notifyListeners();
    return req;
  }

  Future<void> respondToRequest(String requestId, {required bool accept}) async {
    _requests = _requests
        .map(
          (r) => r.id == requestId
              ? r.copyWith(status: accept ? 'accepted' : 'declined')
              : r,
        )
        .toList();
    await _persistRequests();
    notifyListeners();
  }

  Future<void> _persistRequests() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _scopedRequestsKey,
      jsonEncode(_requests.map((r) => r.toJson()).toList()),
    );
  }
}
