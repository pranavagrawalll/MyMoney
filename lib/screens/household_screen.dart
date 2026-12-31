import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/services/group_splitting_service.dart';
import 'package:mymoney/services/household_sync_service.dart';
import 'package:mymoney/services/input_sanitizer.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/account_qr_dialog.dart';
import 'package:mymoney/widgets/app_animations.dart';

/// Unified Group Splitting (Splitwise-style) & Household Budgets workspace.
/// Supports adding real users directly by username/email/phone, mobile Contacts
/// discovery with fuzzy search (up to 2 typos), Accept/Decline requests, and
/// per-account / per-group QR code invites.
class HouseholdScreen extends StatefulWidget {
  final Color accentColor;
  final bool embedded;
  final VoidCallback? onChanged;
  const HouseholdScreen({
    super.key,
    this.accentColor = const Color(0xFF064635),
    this.embedded = false,
    this.onChanged,
  });

  @override
  State<HouseholdScreen> createState() => _HouseholdScreenState();
}

class _HouseholdScreenState extends State<HouseholdScreen> {
  final HouseholdSyncService _service = HouseholdSyncService.instance;
  final GroupSplittingService _splitService = GroupSplittingService.instance;
  List<HouseholdGroup> _groups = const [];
  bool _loading = true;
  int _activeTab = 0; // 0 = Groups, 1 = Requests

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final groups = await _service.loadGroups();
    await _splitService.loadRequests();
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _loading = false;
    });
  }

  Future<void> _addIdentifierToGroup(
    HouseholdGroup group,
    String rawIdentifier, {
    String? displayLabel,
  }) async {
    final clean = InputSanitizer.sanitizeDisplayText(
      rawIdentifier,
      maxLength: 80,
    );
    if (clean.isEmpty) return;
    final currentUser = AuthService.instance.currentAccount;
    await _splitService.sendRequest(
      groupId: group.id,
      groupName: group.name,
      fromIdentifier: currentUser?.username ?? 'Me',
      targetIdentifier: clean,
    );
    final label = (displayLabel?.trim().isNotEmpty == true)
        ? displayLabel!.trim()
        : clean;
    final alreadyMember = group.members.any(
      (m) => m.toLowerCase() == label.toLowerCase(),
    );
    if (!alreadyMember) {
      final nextGroups = _groups
          .map(
            (g) => g.id == group.id
                ? g.copyWith(members: [...g.members, label])
                : g,
          )
          .toList();
      await _service.saveGroups(nextGroups);
      widget.onChanged?.call();
    }
    await _load();
  }

  Future<void> _openJoinGroupByQrFlow() async {
    final raw = await showScanQrPayloadDialog(
      context,
      title: 'Join Group via QR',
      hintText: 'mymoney://group?id=...&n=Goa+Trip',
      subtitle:
          'Scan a Group Splitting QR code with your camera or paste the group invite link to join directly.',
      accentColor: widget.accentColor,
    );
    if (!mounted || raw == null || raw.isEmpty) return;

    final parsedGroup = GroupSplittingService.parseGroupQrPayload(raw);
    if (parsedGroup == null) {
      // Also handle scanning a friend's personal QR gracefully.
      final parsedFriend = GroupSplittingService.parseAccountQrPayload(raw);
      if (parsedFriend != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Scanned friend QR for @${parsedFriend.username}. Open any group → Add Member → Scan QR to add them.',
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Invalid QR code. Expected a MyMoney Group QR link (mymoney://group?...).',
          ),
        ),
      );
      return;
    }

    final currentUser = AuthService.instance.currentAccount;
    final myLabel = currentUser?.fullName.trim().isNotEmpty == true
        ? currentUser!.fullName.trim()
        : (currentUser?.username.trim().isNotEmpty == true
              ? '@${currentUser!.username}'
              : 'Me');
    final existingIdx = _groups.indexWhere((g) => g.id == parsedGroup.id);
    if (existingIdx >= 0) {
      final existing = _groups[existingIdx];
      final members = existing.members.contains(myLabel)
          ? existing.members
          : [...existing.members, myLabel];
      final nextGroups = _groups
          .map((g) => g.id == existing.id ? g.copyWith(members: members) : g)
          .toList();
      await _service.saveGroups(nextGroups);
      widget.onChanged?.call();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You are in "${existing.name}".')),
      );
      return;
    }

    final initialMembers = <String>[
      if (parsedGroup.invitedBy.isNotEmpty &&
          parsedGroup.invitedBy.toLowerCase() != myLabel.toLowerCase())
        parsedGroup.invitedBy,
      myLabel,
    ];
    final joinedGroup = HouseholdGroup(
      id: parsedGroup.id,
      name: parsedGroup.name,
      monthlyBudget: parsedGroup.monthlyBudget,
      members: initialMembers,
      expenses: const [],
      createdAt: DateTime.now(),
    );
    await _service.saveGroups([..._groups, joinedGroup]);
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    setState(() => _activeTab = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Joined group "${joinedGroup.name}" via QR code!'),
      ),
    );
  }

  Future<void> _openAddMemberSheet(HouseholdGroup group) async {
    final identifierCtrl = TextEditingController();
    final searchCtrl = TextEditingController();
    var contacts = <SplitContactCandidate>[];
    var contactsLoaded = false;
    var mode = 'username'; // username | email | phone | contacts | qr

    final currentUser = AuthService.instance.currentAccount;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final filteredContacts = _splitService.fuzzySearchContacts(
            searchCtrl.text,
            contacts,
          );
          final registeredUsers = AuthService.instance.allRegisteredAccounts;
          final query = identifierCtrl.text.trim();
          final registeredMatches = query.isEmpty
              ? const <SplitContactCandidate>[]
              : _splitService.fuzzySearchContacts(
                  query,
                  registeredUsers
                      .map(
                        (a) => SplitContactCandidate(
                          name: a.fullName,
                          username: a.username,
                          email: a.email,
                          phone: a.phoneNumber,
                          isRegistered: true,
                        ),
                      )
                      .toList(),
                );
          final (label, hint, icon, keyboardType) = switch (mode) {
            'email' => (
              'Email ID',
              'rahul@example.com',
              Icons.email_outlined,
              TextInputType.emailAddress,
            ),
            'phone' => (
              'Phone Number',
              '+91 98765 43210',
              Icons.phone_outlined,
              TextInputType.phone,
            ),
            _ => (
              'Username',
              '@rahul',
              Icons.alternate_email_rounded,
              TextInputType.text,
            ),
          };
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                4,
                18,
                MediaQuery.viewInsetsOf(ctx).bottom + 18,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Add Member to ${group.name}',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose how to add or invite a member. Registered users receive an Accept/Decline request.',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final opt in const [
                          ('username', 'Username', Icons.alternate_email_rounded),
                          ('email', 'Email ID', Icons.email_outlined),
                          ('phone', 'Phone', Icons.phone_outlined),
                          ('contacts', 'Contacts', Icons.contacts_rounded),
                          ('qr', 'Scan QR', Icons.qr_code_scanner_rounded),
                        ])
                          ChoiceChip(
                            key: ValueKey('add_member_mode_${opt.$1}'),
                            avatar: Icon(opt.$3, size: 16),
                            label: Text(opt.$2),
                            selected: mode == opt.$1,
                            onSelected: (_) =>
                                setModalState(() => mode = opt.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (mode == 'qr') ...[
                      FilledButton.icon(
                        key: const ValueKey('add_member_scan_qr_btn'),
                        style: FilledButton.styleFrom(
                          backgroundColor: widget.accentColor,
                        ),
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        label: const Text('Scan or Paste Friend QR'),
                        onPressed: () async {
                          final raw = await showScanQrPayloadDialog(
                            ctx,
                            title: 'Scan Friend QR',
                            hintText: 'mymoney://friend?id=...&u=rahul',
                            accentColor: widget.accentColor,
                          );
                          if (!ctx.mounted || raw == null) return;
                          final parsed =
                              GroupSplittingService.parseAccountQrPayload(raw);
                          if (parsed == null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Invalid Friend QR code. Expected mymoney://friend?...',
                                ),
                              ),
                            );
                            return;
                          }
                          final identifier = parsed.username.isNotEmpty
                              ? '@${parsed.username}'
                              : parsed.name;
                          await _addIdentifierToGroup(
                            group,
                            identifier,
                            displayLabel: parsed.name.isNotEmpty
                                ? parsed.name
                                : identifier,
                          );
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Added $identifier to ${group.name}.',
                                ),
                              ),
                            );
                            Navigator.of(ctx).pop();
                          }
                        },
                      ),
                    ] else if (mode == 'contacts') ...[
                      if (!kIsWeb &&
                          (defaultTargetPlatform == TargetPlatform.android ||
                              defaultTargetPlatform == TargetPlatform.iOS))
                        OutlinedButton.icon(
                          key: const ValueKey('group_load_contacts_btn'),
                          icon: const Icon(Icons.contacts_rounded, size: 18),
                          label: Text(
                            contactsLoaded
                                ? 'Refresh Device Contacts'
                                : 'Browse Device Contacts (Add / Invite)',
                          ),
                          onPressed: () async {
                            final res = await _splitService
                                .loadDeviceContactsIfSupported(
                                  knownRegisteredAccounts: registeredUsers,
                                );
                            setModalState(() {
                              contacts = res.contacts;
                              contactsLoaded = true;
                            });
                          },
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(ctx)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Device Contacts browsing is available on Android and iOS. On desktop/web, add by Username, Email ID, Phone Number, or QR.',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      if (contactsLoaded) ...[
                        const SizedBox(height: 10),
                        TextField(
                          key: const ValueKey('group_contacts_fuzzy_search'),
                          controller: searchCtrl,
                          onChanged: (_) => setModalState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Search contacts (up to 2 typos)…',
                            prefixIcon: Icon(Icons.search_rounded),
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final c in filteredContacts.take(15))
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(c.name),
                            subtitle: Text(c.preferredIdentifier),
                            trailing: FilledButton.tonal(
                              onPressed: () async {
                                await _addIdentifierToGroup(
                                  group,
                                  c.preferredIdentifier,
                                  displayLabel: c.name,
                                );
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        c.isRegistered
                                            ? 'Group request sent to ${c.name}.'
                                            : 'Invite prepared for ${c.name}.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Text(c.isRegistered ? 'Add' : 'Invite'),
                            ),
                          ),
                      ],
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey(
                                'group_member_identifier_field',
                              ),
                              controller: identifierCtrl,
                              keyboardType: keyboardType,
                              onChanged: (_) => setModalState(() {}),
                              decoration: InputDecoration(
                                labelText: label,
                                hintText: hint,
                                prefixIcon: Icon(icon, size: 18),
                                isDense: true,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            key: const ValueKey('group_member_add_submit_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: widget.accentColor,
                            ),
                            onPressed: () async {
                              final raw = InputSanitizer.sanitizeDisplayText(
                                identifierCtrl.text,
                                maxLength: 80,
                              );
                              if (raw.isEmpty) return;
                              final isRegistered = registeredMatches.any(
                                (m) =>
                                    m.preferredIdentifier.toLowerCase() ==
                                        raw.toLowerCase() ||
                                    (m.username != null &&
                                        '@${m.username}'.toLowerCase() ==
                                            raw.toLowerCase()) ||
                                    (m.email != null &&
                                        m.email!.toLowerCase() ==
                                            raw.toLowerCase()),
                              );
                              await _addIdentifierToGroup(group, raw);
                              identifierCtrl.clear();
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isRegistered
                                          ? 'Group request sent to $raw.'
                                          : 'Invite sent to $raw for ${group.name}.',
                                    ),
                                  ),
                                );
                                Navigator.of(ctx).pop();
                              }
                            },
                            child: Text(
                              registeredMatches.isNotEmpty ? 'Add' : 'Invite',
                            ),
                          ),
                        ],
                      ),
                      if (registeredMatches.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        for (final m in registeredMatches.take(5))
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: widget.accentColor.withValues(
                                alpha: 0.14,
                              ),
                              child: Text(
                                m.name.isNotEmpty
                                    ? m.name[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: widget.accentColor,
                                ),
                              ),
                            ),
                            title: Text(m.name),
                            subtitle: Text(m.preferredIdentifier),
                            trailing: FilledButton.tonal(
                              onPressed: () async {
                                await _addIdentifierToGroup(
                                  group,
                                  m.preferredIdentifier,
                                  displayLabel: m.name,
                                );
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Added ${m.name} to ${group.name} (request sent to ${currentUser?.username ?? 'user'}).',
                                      ),
                                    ),
                                  );
                                  Navigator.of(ctx).pop();
                                }
                              },
                              child: const Text('Add'),
                            ),
                          ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    identifierCtrl.dispose();
    searchCtrl.dispose();
  }

  Future<void> _openGroupDialog({HouseholdGroup? existing}) async {
    final l10n = AppLocalizations.of(context);
    final currentUser = AuthService.instance.currentAccount;
    final selfLabel = currentUser?.fullName.trim().isNotEmpty == true
        ? currentUser!.fullName.trim()
        : (currentUser?.username.trim().isNotEmpty == true
              ? '@${currentUser!.username}'
              : 'Me');
    final result = await showDialog<_GroupEditorResult>(
      context: context,
      builder: (_) => _GroupEditorDialog(
        existing: existing,
        selfLabel: selfLabel,
        accentColor: widget.accentColor,
        splitService: _splitService,
      ),
    );
    if (result == null) return;
    final members = result.members.isEmpty ? [selfLabel] : result.members;
    final groupId =
        existing?.id ?? 'grp_${DateTime.now().microsecondsSinceEpoch}';

    final updatedGroup = HouseholdGroup(
      id: groupId,
      name: result.name,
      monthlyBudget: result.monthlyBudget,
      members: members,
      expenses: existing?.expenses ?? const [],
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    final next = existing == null
        ? [..._groups, updatedGroup]
        : _groups.map((g) => g.id == existing.id ? updatedGroup : g).toList();
    await _service.saveGroups(next);
    // Send real invite requests for any newly added users.
    for (final entry in result.pendingInviteIdentifiers.entries) {
      final wasAlreadyMember =
          existing?.members.any(
            (m) => m.toLowerCase() == entry.key.toLowerCase(),
          ) ??
          false;
      if (!wasAlreadyMember &&
          entry.key.toLowerCase() != selfLabel.toLowerCase()) {
        await _splitService.sendRequest(
          groupId: groupId,
          groupName: result.name,
          fromIdentifier: currentUser?.username ?? selfLabel,
          targetIdentifier: entry.value,
        );
      }
    }
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text(
            existing == null
                ? l10n.householdGroupCreated
                : l10n.householdGroupUpdated,
          ),
        ),
      );
  }

  Future<void> _deleteGroup(HouseholdGroup group) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.householdDeleteGroupTitle),
        content: Text(l10n.householdDeleteGroupConfirm(group.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final previousGroups = List<HouseholdGroup>.from(_groups);
    final next = _groups.where((g) => g.id != group.id).toList();
    await _service.saveGroups(next);
    widget.onChanged?.call();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
          dismissDirection: DismissDirection.horizontal,
          content: Text(l10n.householdGroupDeleted(group.name)),
          action: SnackBarAction(
            label: l10n.safeKeepingUndo,
            onPressed: () async {
              await _service.saveGroups(previousGroups);
              widget.onChanged?.call();
              await _load();
            },
          ),
        ),
      );
  }

  Future<void> _addExpense(HouseholdGroup group) async {
    final l10n = AppLocalizations.of(context);
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var paidBy = group.members.first;
    final splitSet = Set<String>.from(group.members);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(l10n.householdAddExpenseTitle(group.name)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: descCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.householdExpenseDescriptionLabel,
                    hintText: l10n.householdExpenseDescriptionHint,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.amountInrLabel,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: paidBy,
                  decoration: InputDecoration(
                    labelText: l10n.householdPaidByLabel,
                    border: OutlineInputBorder(),
                  ),
                  items: group.members
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => paidBy = v);
                  },
                ),
                const SizedBox(height: 10),
                Text(l10n.householdSplitEquallyLabel),
                Wrap(
                  spacing: 6,
                  children: group.members.map((m) {
                    final selected = splitSet.contains(m);
                    return FilterChip(
                      label: Text(m),
                      selected: selected,
                      onSelected: (v) {
                        setModalState(() {
                          if (v) {
                            splitSet.add(m);
                          } else if (splitSet.length > 1) {
                            splitSet.remove(m);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.accentColor,
              ),
              onPressed: () {
                final amt = double.tryParse(amtCtrl.text.trim());
                if (descCtrl.text.trim().isEmpty ||
                    amt == null ||
                    !amt.isFinite ||
                    amt <= 0) {
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: Text(l10n.add),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final expense = HouseholdExpense(
      id: 'hexp_${DateTime.now().microsecondsSinceEpoch}',
      groupId: group.id,
      description: descCtrl.text.trim(),
      amount: double.parse(amtCtrl.text.trim()),
      paidBy: paidBy,
      splitAmong: splitSet.toList(),
      expenseDate: DateTime.now(),
    );
    final updated = _groups.map((g) {
      if (g.id != group.id) return g;
      return HouseholdGroup(
        id: g.id,
        name: g.name,
        monthlyBudget: g.monthlyBudget,
        members: g.members,
        expenses: [expense, ...g.expenses],
        createdAt: g.createdAt,
      );
    }).toList();
    await _service.saveGroups(updated);
    widget.onChanged?.call();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final currentUser = AuthService.instance.currentAccount;
    final pendingCount = _splitService.pendingRequests.length;
    final content = _loading
        ? const Center(child: CircularProgressIndicator())
        : ListenableBuilder(
            listenable: _splitService,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                SegmentedButton<int>(
                  segments: [
                    const ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.groups_rounded, size: 18),
                      label: Text('Groups'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
                      label: Text(
                        pendingCount > 0
                            ? 'Requests ($pendingCount)'
                            : 'Requests',
                      ),
                    ),
                  ],
                  selected: {_activeTab},
                  onSelectionChanged: (s) =>
                      setState(() => _activeTab = s.first),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      key: const ValueKey('group_join_qr_button'),
                      onPressed: _openJoinGroupByQrFlow,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: const Text('Join Group · Scan QR'),
                    ),
                    if (currentUser != null)
                      OutlinedButton.icon(
                        key: const ValueKey('group_my_qr_button'),
                        onPressed: () => showAccountQrDialog(
                          context,
                          account: currentUser,
                          accentColor: widget.accentColor,
                        ),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('My QR'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  child: _activeTab == 1
                      ? Column(
                          key: const ValueKey('group_requests_tab'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_splitService.requests.isEmpty)
                              const Card(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: Text(
                                      'No group or friend requests yet.',
                                    ),
                                  ),
                                ),
                              )
                            else
                              for (final req in _splitService.requests)
                                Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: widget.accentColor
                                          .withValues(alpha: 0.14),
                                      child: Icon(
                                        Icons.person_add_alt_1_rounded,
                                        color: widget.accentColor,
                                      ),
                                    ),
                                    title: Text(
                                      req.groupName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'From ${req.fromIdentifier} → ${req.targetIdentifier} · ${req.status.toUpperCase()}',
                                    ),
                                    trailing: req.isPending
                                        ? Wrap(
                                            spacing: 4,
                                            children: [
                                              TextButton(
                                                onPressed: () => _splitService
                                                    .respondToRequest(
                                                      req.id,
                                                      accept: false,
                                                    ),
                                                child: const Text('Decline'),
                                              ),
                                              FilledButton(
                                                style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      widget.accentColor,
                                                ),
                                                onPressed: () => _splitService
                                                    .respondToRequest(
                                                      req.id,
                                                      accept: true,
                                                    ),
                                                child: const Text('Accept'),
                                              ),
                                            ],
                                          )
                                        : Chip(label: Text(req.status)),
                                  ),
                                ),
                          ],
                        )
                      : Column(
                          key: const ValueKey('group_list_tab'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: widget.accentColor.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.verified_user_outlined,
                                    size: 16,
                                    color: widget.accentColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l10n.householdSyncNotice,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: widget.accentColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (_groups.isEmpty)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.groups_outlined,
                                        size: 42,
                                        color: widget.accentColor,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        l10n.householdEmptyTitle,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        l10n.householdEmptyMessage,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              for (final entry in _groups.asMap().entries)
                                AnimatedEntrance(
                                  index: entry.key,
                                  child: _buildGroupCard(theme, entry.value),
                                ),
                          ],
                        ),
                ),
              ],
            ),
          );

    if (widget.embedded) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: widget.accentColor,
          foregroundColor: Colors.white,
          onPressed: () => _openGroupDialog(),
          icon: const Icon(Icons.group_add_outlined),
          label: Text(l10n.householdNewGroup),
        ),
        body: content,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).householdTitle),
        actions: [
          if (currentUser != null)
            IconButton(
              key: const ValueKey('group_show_qr_button'),
              tooltip: 'My QR Code',
              icon: const Icon(Icons.qr_code_2_rounded),
              onPressed: () => showAccountQrDialog(
                context,
                account: currentUser,
                accentColor: widget.accentColor,
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        onPressed: () => _openGroupDialog(),
        icon: const Icon(Icons.group_add_outlined),
        label: Text(l10n.householdNewGroup),
      ),
      body: content,
    );
  }

  Widget _buildGroupCard(ThemeData theme, HouseholdGroup group) {
    final l10n = AppLocalizations.of(context);
    final settlements = group.computeSettlements();
    final progress = group.monthlyBudget > 0
        ? (group.totalSpent / group.monthlyBudget).clamp(0.0, 1.0)
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${group.members.join(', ')} • ${l10n.householdGroupExpenseCount(group.expenses.length)}',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final m in group.members)
                            Chip(
                              key: ValueKey('group_member_chip_${group.id}_$m'),
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(
                                Icons.person_outline_rounded,
                                size: 15,
                                color: widget.accentColor,
                              ),
                              label: Text(
                                m,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ActionChip(
                            key: ValueKey('group_add_user_${group.id}'),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: widget.accentColor.withValues(
                              alpha: 0.12,
                            ),
                            side: BorderSide(
                              color: widget.accentColor.withValues(alpha: 0.35),
                            ),
                            avatar: Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 14,
                              color: widget.accentColor,
                            ),
                            label: Text(
                              'Add User',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: widget.accentColor,
                              ),
                            ),
                            onPressed: () => _openAddMemberSheet(group),
                          ),
                          ActionChip(
                            key: ValueKey('group_share_qr_${group.id}'),
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(
                              Icons.qr_code_2_rounded,
                              size: 14,
                            ),
                            label: const Text(
                              'Group QR',
                              style: TextStyle(fontSize: 11.5),
                            ),
                            onPressed: () => showGroupQrDialog(
                              context,
                              group: group,
                              invitedBy:
                                  AuthService.instance.currentAccount?.fullName ??
                                  '',
                              accentColor: widget.accentColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _addExpense(group),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l10n.expenseLabel),
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: l10n.safeKeepingActions,
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openGroupDialog(existing: group);
                    } else if (action == 'delete') {
                      _deleteGroup(group);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text(l10n.householdEditGroupDialogTitle),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Color(0xFFB91C1C),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.householdDeleteGroupTitle,
                            style: const TextStyle(color: Color(0xFFB91C1C)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (group.monthlyBudget > 0) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                borderRadius: BorderRadius.circular(6),
                color: progress > 0.9 ? Colors.red : widget.accentColor,
                backgroundColor: widget.accentColor.withValues(alpha: 0.12),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.householdSpentOf(
                  CurrencyFormatter.format(group.totalSpent),
                  CurrencyFormatter.format(group.monthlyBudget),
                ),
                style: theme.textTheme.labelSmall,
              ),
            ],
            if (settlements.isNotEmpty) ...[
              const Divider(height: 18),
              Text(
                l10n.householdSettleUpBalances,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              for (final s in settlements)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: widget.accentColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.householdSettlementOwes(
                            s.fromMember,
                            s.toMember,
                          ),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(s.amount, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: widget.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GroupEditorResult {
  final String name;
  final double monthlyBudget;
  final List<String> members;
  final Map<String, String> pendingInviteIdentifiers;

  const _GroupEditorResult({
    required this.name,
    required this.monthlyBudget,
    required this.members,
    required this.pendingInviteIdentifiers,
  });
}

class _GroupEditorDialog extends StatefulWidget {
  final HouseholdGroup? existing;
  final String selfLabel;
  final Color accentColor;
  final GroupSplittingService splitService;

  const _GroupEditorDialog({
    required this.existing,
    required this.selfLabel,
    required this.accentColor,
    required this.splitService,
  });

  @override
  State<_GroupEditorDialog> createState() => _GroupEditorDialogState();
}

class _GroupEditorDialogState extends State<_GroupEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _budgetCtrl;
  final TextEditingController _userCtrl = TextEditingController();
  final TextEditingController _contactSearchCtrl = TextEditingController();
  late final List<String> _members;
  final Map<String, String> _pendingInviteIdentifiers = {};
  List<SplitContactCandidate> _contacts = const [];
  bool _contactsLoaded = false;
  String _mode = 'username'; // username | email | phone | contacts | qr

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _budgetCtrl = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.monthlyBudget.toStringAsFixed(0)
          : '30000',
    );
    _members = [
      if (widget.existing != null)
        ...widget.existing!.members
      else
        widget.selfLabel,
    ];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _budgetCtrl.dispose();
    _userCtrl.dispose();
    _contactSearchCtrl.dispose();
    super.dispose();
  }

  void _addMemberCandidate(String identifier, {String? displayLabel}) {
    final cleanId = InputSanitizer.sanitizeDisplayText(
      identifier,
      maxLength: 80,
    );
    if (cleanId.isEmpty) return;
    final label = (displayLabel?.trim().isNotEmpty == true)
        ? InputSanitizer.sanitizeDisplayText(
            displayLabel!.trim(),
            maxLength: 60,
          )
        : cleanId;
    final exists = _members.any((m) => m.toLowerCase() == label.toLowerCase());
    if (!exists) {
      _members.add(label);
      _pendingInviteIdentifiers[label] = cleanId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final registeredUsers = AuthService.instance.allRegisteredAccounts;
    final query = _userCtrl.text.trim();
    final registeredMatches = query.isEmpty
        ? const <SplitContactCandidate>[]
        : widget.splitService.fuzzySearchContacts(
            query,
            registeredUsers
                .map(
                  (a) => SplitContactCandidate(
                    name: a.fullName,
                    username: a.username,
                    email: a.email,
                    phone: a.phoneNumber,
                    isRegistered: true,
                  ),
                )
                .toList(),
          );
    final filteredContacts = widget.splitService.fuzzySearchContacts(
      _contactSearchCtrl.text,
      _contacts,
    );
    final (label, hint, icon, keyboardType) = switch (_mode) {
      'email' => (
        'Email ID',
        'rahul@example.com',
        Icons.email_outlined,
        TextInputType.emailAddress,
      ),
      'phone' => (
        'Phone Number',
        '+91 98765 43210',
        Icons.phone_outlined,
        TextInputType.phone,
      ),
      _ => (
        'Username',
        '@rahul',
        Icons.alternate_email_rounded,
        TextInputType.text,
      ),
    };

    return AlertDialog(
      title: Text(
        widget.existing == null
            ? l10n.householdCreateGroupDialogTitle
            : l10n.householdEditGroupDialogTitle,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('group_name_field'),
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.householdGroupNameLabel,
                  hintText: l10n.householdGroupNameHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _budgetCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.householdMonthlyBudgetLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Members (${_members.length})',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in _members)
                    InputChip(
                      avatar: const Icon(
                        Icons.person_outline_rounded,
                        size: 16,
                      ),
                      label: Text(
                        m,
                        style: const TextStyle(fontSize: 12),
                      ),
                      onDeleted:
                          (m.toLowerCase() == widget.selfLabel.toLowerCase() &&
                              _members.length == 1)
                          ? null
                          : () => setState(() {
                              _members.remove(m);
                              _pendingInviteIdentifiers.remove(m);
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Add real users directly',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final opt in const [
                    ('username', 'Username', Icons.alternate_email_rounded),
                    ('email', 'Email ID', Icons.email_outlined),
                    ('phone', 'Phone', Icons.phone_outlined),
                    ('contacts', 'Contacts', Icons.contacts_rounded),
                    ('qr', 'Scan QR', Icons.qr_code_scanner_rounded),
                  ])
                    ChoiceChip(
                      key: ValueKey('dialog_add_member_mode_${opt.$1}'),
                      avatar: Icon(opt.$3, size: 15),
                      label: Text(
                        opt.$2,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      visualDensity: VisualDensity.compact,
                      selected: _mode == opt.$1,
                      onSelected: (_) => setState(() => _mode = opt.$1),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (_mode == 'qr') ...[
                FilledButton.tonalIcon(
                  key: const ValueKey('dialog_scan_friend_qr_btn'),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Scan or Paste Friend QR'),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final raw = await showScanQrPayloadDialog(
                      context,
                      title: 'Scan Friend QR',
                      hintText: 'mymoney://friend?id=...&u=rahul',
                      accentColor: widget.accentColor,
                    );
                    if (!mounted || raw == null) return;
                    final parsed =
                        GroupSplittingService.parseAccountQrPayload(raw);
                    if (parsed == null) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Invalid Friend QR code. Expected mymoney://friend?...',
                          ),
                        ),
                      );
                      return;
                    }
                    final idStr = parsed.username.isNotEmpty
                        ? '@${parsed.username}'
                        : parsed.name;
                    setState(() {
                      _addMemberCandidate(
                        idStr,
                        displayLabel: parsed.name.isNotEmpty
                            ? parsed.name
                            : idStr,
                      );
                    });
                  },
                ),
              ] else if (_mode == 'contacts') ...[
                if (!kIsWeb &&
                    (defaultTargetPlatform == TargetPlatform.android ||
                        defaultTargetPlatform == TargetPlatform.iOS))
                  OutlinedButton.icon(
                    key: const ValueKey('dialog_load_contacts_btn'),
                    icon: const Icon(Icons.contacts_rounded, size: 18),
                    label: Text(
                      _contactsLoaded
                          ? 'Refresh Device Contacts'
                          : 'Browse Device Contacts',
                    ),
                    onPressed: () async {
                      final res = await widget.splitService
                          .loadDeviceContactsIfSupported(
                            knownRegisteredAccounts: registeredUsers,
                          );
                      if (!mounted) return;
                      setState(() {
                        _contacts = res.contacts;
                        _contactsLoaded = true;
                      });
                    },
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Device Contacts browsing is available on Android and iOS. Add by Username, Email ID, Phone Number, or QR here.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                if (_contactsLoaded) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _contactSearchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search contacts (up to 2 typos)…',
                      prefixIcon: Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  for (final c in filteredContacts.take(8))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(c.name),
                      subtitle: Text(c.preferredIdentifier),
                      trailing: TextButton(
                        onPressed: () => setState(() {
                          _addMemberCandidate(
                            c.preferredIdentifier,
                            displayLabel: c.name,
                          );
                        }),
                        child: Text(c.isRegistered ? 'Add' : 'Invite'),
                      ),
                    ),
                ],
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('create_group_members_field'),
                        controller: _userCtrl,
                        keyboardType: keyboardType,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: label,
                          hintText: hint,
                          prefixIcon: Icon(icon, size: 18),
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      key: const ValueKey('dialog_add_member_submit_btn'),
                      onPressed: () {
                        final raw = InputSanitizer.sanitizeDisplayText(
                          _userCtrl.text,
                          maxLength: 80,
                        );
                        if (raw.isEmpty) return;
                        setState(() {
                          _addMemberCandidate(raw);
                          _userCtrl.clear();
                        });
                      },
                      child: Text(
                        registeredMatches.isNotEmpty ? 'Add' : 'Invite',
                      ),
                    ),
                  ],
                ),
                if (registeredMatches.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  for (final m in registeredMatches.take(4))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: widget.accentColor.withValues(
                          alpha: 0.14,
                        ),
                        child: Text(
                          m.name.isNotEmpty ? m.name[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: widget.accentColor,
                          ),
                        ),
                      ),
                      title: Text(m.name),
                      subtitle: Text(m.preferredIdentifier),
                      trailing: TextButton(
                        onPressed: () => setState(() {
                          _addMemberCandidate(
                            m.preferredIdentifier,
                            displayLabel: m.name,
                          );
                          _userCtrl.clear();
                        }),
                        child: const Text('Add'),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            final parsedBudget = double.tryParse(_budgetCtrl.text.trim());
            final cleanBudget =
                parsedBudget != null &&
                    parsedBudget.isFinite &&
                    parsedBudget > 0
                ? parsedBudget
                : 0.0;
            Navigator.of(context).pop(
              _GroupEditorResult(
                name: name,
                monthlyBudget: cleanBudget,
                members: List<String>.from(_members),
                pendingInviteIdentifiers: Map<String, String>.from(
                  _pendingInviteIdentifiers,
                ),
              ),
            );
          },
          child: Text(
            widget.existing == null ? l10n.householdCreate : l10n.save,
          ),
        ),
      ],
    );
  }
}
