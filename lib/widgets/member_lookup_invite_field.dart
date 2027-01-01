import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/services/member_link_service.dart';

/// Reusable database-backed Member Lookup & Invite picker (username / phone /
/// email) placed right above Principal Amount in Lending/Borrowing and
/// Safekeeping modals so member adding works seamlessly like Group Splitting.
class MemberLookupInviteField extends StatefulWidget {
  final TextEditingController memberNameController;
  final TextEditingController memberIdController;
  final Color accentColor;
  final String keyPrefix;
  final String helperText;
  final List<UserAccount>? localAccountsOverride;
  final VoidCallback? onChanged;

  const MemberLookupInviteField({
    super.key,
    required this.memberNameController,
    required this.memberIdController,
    required this.accentColor,
    required this.keyPrefix,
    this.helperText =
        'Search by username, phone, or email to send an invite. Accepted members get reminders; rejections notify you.',
    this.localAccountsOverride,
    this.onChanged,
  });

  @override
  State<MemberLookupInviteField> createState() =>
      _MemberLookupInviteFieldState();
}

class _MemberLookupInviteFieldState extends State<MemberLookupInviteField> {
  Timer? _debounce;
  bool _searching = false;
  List<MemberLookupCandidate> _matches = const [];
  List<UserAccount> _localAccounts = const [];
  String? _selectedBadge;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
    if (widget.memberIdController.text.trim().isNotEmpty) {
      _selectedBadge = widget.memberNameController.text.trim().isNotEmpty
          ? '${widget.memberNameController.text.trim()} (${widget.memberIdController.text.trim()})'
          : widget.memberIdController.text.trim();
    }
  }

  void _loadAccounts() {
    if (widget.localAccountsOverride != null) {
      _localAccounts = widget.localAccountsOverride!;
      return;
    }
    try {
      _localAccounts = AuthService.instance.allRegisteredAccounts;
    } catch (_) {
      // Safe fallback in isolated tests.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    widget.onChanged?.call();
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      setState(() {
        _matches = const [];
        _searching = false;
        _selectedBadge = null;
      });
      return;
    }
    setState(() {
      _searching = true;
      _selectedBadge = null;
    });
    _debounce = Timer(const Duration(milliseconds: 220), () async {
      final results = await MemberLinkService.instance.searchUsers(
        q,
        localAccounts: widget.localAccountsOverride ?? _localAccounts,
        excludeAccountId: AuthService.instance.currentAccount?.id,
      );
      if (!mounted) return;
      setState(() {
        _matches = results;
        _searching = false;
      });
    });
  }

  void _selectCandidate(MemberLookupCandidate candidate) {
    widget.memberNameController.text = candidate.fullName;
    widget.memberIdController.text = candidate.preferredIdentifier;
    setState(() {
      _selectedBadge =
          '${candidate.fullName} (${candidate.preferredIdentifier})';
      _matches = const [];
      _searching = false;
    });
    widget.onChanged?.call();
  }

  void _clearMember() {
    widget.memberNameController.clear();
    widget.memberIdController.clear();
    setState(() {
      _selectedBadge = null;
      _matches = const [];
      _searching = false;
    });
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    final theme = Theme.of(context);
    return Container(
      key: ValueKey('${widget.keyPrefix}_member_lookup_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person_add_alt_1_rounded, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Add Member (Optional)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              if (_selectedBadge != null ||
                  widget.memberIdController.text.trim().isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  onPressed: _clearMember,
                  child: const Text('Clear', style: TextStyle(fontSize: 11.5)),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            widget.helperText,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: ValueKey('${widget.keyPrefix}_member_id_field'),
            controller: widget.memberIdController,
            onChanged: _onQueryChanged,
            decoration: InputDecoration(
              isDense: true,
              labelText: 'Username, Phone, or Email ID',
              hintText: '@username, 98765..., or email@domain.com',
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          if (_selectedBadge != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF059669).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF059669).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: Color(0xFF059669),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Invite will be sent to $_selectedBadge',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_matches.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              constraints: const BoxConstraints(maxHeight: 150),
              child: Material(
                color: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.25),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: _matches.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final m = _matches[i];
                  return ListTile(
                    key: ValueKey('${widget.keyPrefix}_member_match_$i'),
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 0,
                    ),
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: accent.withValues(alpha: 0.14),
                      child: Text(
                        m.fullName.isNotEmpty
                            ? m.fullName[0].toUpperCase()
                            : 'U',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                    title: Text(
                      m.fullName,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      m.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: Text(
                      'Invite',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    onTap: () => _selectCandidate(m),
                  );
                },
              ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextField(
            key: ValueKey('${widget.keyPrefix}_member_name_field'),
            controller: widget.memberNameController,
            onChanged: (_) => widget.onChanged?.call(),
            decoration: const InputDecoration(
              isDense: true,
              labelText: 'Member Name (optional)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
