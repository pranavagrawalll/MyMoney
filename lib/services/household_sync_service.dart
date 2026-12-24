import 'dart:convert';

import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Manages Household Budgets & Shared Group Bill Splitting with unlimited free
/// entries. Persists locally in SharedPreferences and syncs securely to
/// Supabase RLS-protected tables when authenticated.
class HouseholdSyncService {
  HouseholdSyncService._();

  static final HouseholdSyncService instance = HouseholdSyncService._();
  static const String _localKey = 'mymoney_household_groups_v1';

  String get _scopedKey =>
      AccountStorageService.instance.scopedPrefKey(_localKey);

  Future<List<HouseholdGroup>> loadGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scopedKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => HouseholdGroup.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveGroups(List<HouseholdGroup> groups) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _scopedKey,
      jsonEncode(groups.map((g) => g.toJson()).toList()),
    );
    await _syncToSupabaseIfAvailable(groups);
  }

  Future<void> _syncToSupabaseIfAvailable(List<HouseholdGroup> groups) async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;
      for (final g in groups) {
        await client.from('household_groups').upsert({
          'id': g.id,
          'owner_id': user.id,
          'name': g.name,
          'monthly_budget': g.monthlyBudget,
          'members': g.members,
        });
        for (final e in g.expenses) {
          await client.from('household_expenses').upsert({
            'id': e.id,
            'group_id': g.id,
            'created_by': user.id,
            'description': e.description,
            'amount': e.amount,
            'paid_by': e.paidBy,
            'split_among': e.splitAmong,
            'category': e.category,
            'expense_date': e.expenseDate.toIso8601String(),
          });
        }
      }
    } catch (_) {
      // Offline / unconfigured Supabase remains gracefully local.
    }
  }
}
