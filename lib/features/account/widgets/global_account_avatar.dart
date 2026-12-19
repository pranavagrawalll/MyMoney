import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/account/widgets/account_actions.dart';
import 'package:mymoney/features/account/widgets/account_screen.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';

/// Persistent top-right Account avatar button visible across all 5 main tabs.
/// Tapping opens a clean account popover for quick profile access, multi-account
/// switching, adding another account, or logging out.
class GlobalAccountAvatar extends StatelessWidget {
  final AuthService authService;
  final ThemePalette palette;

  const GlobalAccountAvatar({
    super.key,
    required this.authService,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final account = authService.currentAccount;
    if (account == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final signedIn = authService.signedInAccounts;

    return Tooltip(
      message: 'Account (@${account.username})',
      child: PopupMenuButton<String>(
        key: const ValueKey('global_account_avatar_btn'),
        offset: const Offset(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        onSelected: (value) async {
          if (value == 'open_account') {
            await Navigator.of(context).push(
              AnimatedScreenRoute(
                builder: (_) => AccountScreen(
                  authService: authService,
                  palette: palette,
                ),
              ),
            );
          } else if (value == 'add_account') {
            await showAddAnotherAccountChooser(
              context: context,
              authService: authService,
            );
          } else if (value == 'logout') {
            await confirmAndLogOut(
              context: context,
              authService: authService,
            );
          } else if (value == 'delete_account') {
            await confirmAndDeleteAccount(
              context: context,
              authService: authService,
            );
          } else if (value.startsWith('switch:')) {
            final targetId = value.substring('switch:'.length);
            final target = authService.allRegisteredAccounts
                .where((a) => a.id == targetId)
                .firstOrNull;
            if (target != null && context.mounted) {
              await showSwitchAccountPasswordDialog(
                context: context,
                authService: authService,
                targetAccountId: target.id,
                targetUsername: target.username,
              );
            }
          }
        },
        itemBuilder: (menuCtx) {
          final items = <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              enabled: false,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: palette.accent,
                    child: Text(
                      account.initials,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          account.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '@${account.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem<String>(
              value: 'open_account',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.manage_accounts_outlined, size: 20),
                title: Text('Account & Profile'),
              ),
            ),
            const PopupMenuItem<String>(
              value: 'add_account',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.group_add_outlined, size: 20),
                title: Text('Add another account'),
              ),
            ),
          ];

          final others = signedIn.where((a) => a.id != account.id).toList();
          if (others.isNotEmpty) {
            items.add(const PopupMenuDivider());
            for (final other in others) {
              items.add(
                PopupMenuItem<String>(
                  value: 'switch:${other.id}',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 13,
                      backgroundColor: palette.accent.withValues(alpha: 0.14),
                      child: Text(
                        other.initials,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: palette.accent,
                        ),
                      ),
                    ),
                    title: Text('Switch to @${other.username}'),
                  ),
                ),
              );
            }
          }

          items.add(const PopupMenuDivider());
          items.add(
            const PopupMenuItem<String>(
              value: 'logout',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.logout_rounded,
                  size: 20,
                  color: Color(0xFFB91C1C),
                ),
                title: Text(
                  'Log out',
                  style: TextStyle(
                    color: Color(0xFFB91C1C),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
          items.add(
            const PopupMenuItem<String>(
              value: 'delete_account',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.delete_forever_rounded,
                  size: 20,
                  color: Color(0xFF991B1B),
                ),
                title: Text(
                  'Delete Account',
                  style: TextStyle(
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
          return items;
        },
        child: Container(
          margin: const EdgeInsets.only(left: 4),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: palette.accent.withValues(alpha: 0.45),
              width: 1.4,
            ),
          ),
          child: CircleAvatar(
            radius: 15,
            backgroundColor: palette.accent.withValues(alpha: 0.16),
            child: Text(
              account.initials,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: palette.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
