import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/app_notification_service.dart';
import 'package:mymoney/services/member_link_service.dart';
import 'package:mymoney/theme/app_theme.dart';

/// Top-bar bell icon button displaying a live unread badge count and opening
/// the Notification Center sheet on tap.
class NotificationBellButton extends StatelessWidget {
  final ThemePalette palette;
  final ValueChanged<AppNotificationTarget> onNavigate;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? padding;
  final double iconSize;

  const NotificationBellButton({
    super.key,
    required this.palette,
    required this.onNavigate,
    this.constraints,
    this.padding,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    final service = AppNotificationService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final unread = service.unreadCount;
        return Tooltip(
          message: unread > 0 ? 'Notifications ($unread unread)' : 'Notifications',
          child: IconButton(
            key: const ValueKey('topbar_notification_bell_btn'),
            constraints: constraints,
            style: padding != null
                ? IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: padding,
                  )
                : null,
            onPressed: () => showNotificationCenterSheet(
              context: context,
              palette: palette,
              onNavigate: onNavigate,
            ),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  unread > 0
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_outlined,
                  size: iconSize,
                  color: unread > 0 ? palette.accent : null,
                ),
                if (unread > 0)
                  Positioned(
                    right: -6,
                    top: -5,
                    child: Container(
                      key: const ValueKey('topbar_notification_badge'),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          width: 1.2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        unread > 99 ? '99+' : '$unread',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

IconData _iconForTarget(AppNotificationTarget target, String? actionType) {
  if (actionType == 'member_rejected') return Icons.person_off_rounded;
  if (actionType == 'member_request') return Icons.person_add_alt_1_rounded;
  if (actionType == 'member_accepted') return Icons.verified_user_rounded;
  return switch (target) {
    AppNotificationTarget.lending => Icons.handshake_outlined,
    AppNotificationTarget.safekeeping => Icons.lock_outline_rounded,
    AppNotificationTarget.groupSplitting => Icons.groups_rounded,
    AppNotificationTarget.refunds => Icons.receipt_long_outlined,
    AppNotificationTarget.autopay => Icons.autorenew_rounded,
    AppNotificationTarget.budgets => Icons.pie_chart_outline_rounded,
    AppNotificationTarget.updates => Icons.system_update_rounded,
    AppNotificationTarget.transactions => Icons.swap_horiz_rounded,
    AppNotificationTarget.overview => Icons.home_outlined,
    AppNotificationTarget.general => Icons.notifications_outlined,
  };
}

Color _colorForNotification(
  AppNotificationItem item,
  ThemePalette palette,
) {
  if (item.actionType == 'member_rejected') return const Color(0xFFDC2626);
  if (item.actionType == 'member_accepted') return const Color(0xFF059669);
  if (item.actionType == 'member_request') return const Color(0xFF2563EB);
  return switch (item.target) {
    AppNotificationTarget.updates => const Color(0xFFD97706),
    AppNotificationTarget.refunds => const Color(0xFF059669),
    AppNotificationTarget.autopay => const Color(0xFF7C3AED),
    AppNotificationTarget.budgets => const Color(0xFFEA580C),
    _ => palette.accent,
  };
}

String _formatRelativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inSeconds < 45) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${time.day}/${time.month}/${time.year}';
}

/// Opens the Notification Center modal sheet / drawer supporting click-to-jump
/// navigation, inline Accept/Reject member actions, swipe-to-delete, and
/// clear-all management.
Future<void> showNotificationCenterSheet({
  required BuildContext context,
  required ThemePalette palette,
  required ValueChanged<AppNotificationTarget> onNavigate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.42,
      maxChildSize: 0.94,
      builder: (_, scrollController) => _NotificationCenterBody(
        palette: palette,
        scrollController: scrollController,
        onNavigate: (target) {
          Navigator.of(sheetCtx).pop();
          onNavigate(target);
        },
      ),
    ),
  );
}

class _NotificationCenterBody extends StatefulWidget {
  final ThemePalette palette;
  final ScrollController scrollController;
  final ValueChanged<AppNotificationTarget> onNavigate;

  const _NotificationCenterBody({
    required this.palette,
    required this.scrollController,
    required this.onNavigate,
  });

  @override
  State<_NotificationCenterBody> createState() =>
      _NotificationCenterBodyState();
}

class _NotificationCenterBodyState extends State<_NotificationCenterBody> {
  bool _unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final service = AppNotificationService.instance;
    final theme = Theme.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: service,
        builder: (context, _) {
          final allItems = service.items;
          final items = _unreadOnly
              ? allItems.where((e) => !e.isRead).toList()
              : allItems;
          final unread = service.unreadCount;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 14, 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_rounded,
                      color: widget.palette.accent,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notifications',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            unread == 0
                                ? 'All caught up'
                                : '$unread unread notification${unread == 1 ? '' : 's'}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (allItems.isNotEmpty) ...[
                      if (unread > 0)
                        TextButton(
                          key: const ValueKey('notif_mark_all_read_btn'),
                          onPressed: () => service.markAllRead(),
                          child: const Text('Read all'),
                        ),
                      IconButton(
                        key: const ValueKey('notif_clear_all_btn'),
                        tooltip: 'Clear all notifications',
                        onPressed: () => service.clearAll(),
                        icon: const Icon(Icons.delete_sweep_outlined, size: 21),
                      ),
                    ],
                  ],
                ),
              ),
              if (allItems.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Row(
                    children: [
                      FilterChip(
                        label: Text('All (${allItems.length})'),
                        selected: !_unreadOnly,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _unreadOnly = false),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text('Unread ($unread)'),
                        selected: _unreadOnly,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _unreadOnly = true),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 1),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 48,
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.45),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _unreadOnly
                                    ? 'No unread notifications'
                                    : 'No notifications yet',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Member requests, rejections, Lending, Safekeeping, Refund, Autopay, and Budget alerts will appear here.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: widget.scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (ctx, index) {
                          final item = items[index];
                          final accent = _colorForNotification(
                            item,
                            widget.palette,
                          );
                          return Dismissible(
                            key: ValueKey('notif_dismiss_${item.id}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 18),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) =>
                                service.deleteNotification(item.id),
                            child: Material(
                              color: item.isRead
                                  ? theme.colorScheme.surfaceContainerHighest
                                        .withValues(alpha: 0.28)
                                  : accent.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                key: ValueKey('notif_item_${item.id}'),
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  service.markRead(item.id);
                                  widget.onNavigate(item.target);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: item.isRead
                                          ? theme.colorScheme.outline.withValues(
                                              alpha: 0.2,
                                            )
                                          : accent.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: accent.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Icon(
                                              _iconForTarget(
                                                item.target,
                                                item.actionType,
                                              ),
                                              size: 19,
                                              color: accent,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        item.title,
                                                        style: TextStyle(
                                                          fontWeight: item.isRead
                                                              ? FontWeight.w600
                                                              : FontWeight.w800,
                                                          fontSize: 13.5,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    if (!item.isRead)
                                                      Container(
                                                        width: 7,
                                                        height: 7,
                                                        decoration: BoxDecoration(
                                                          color: accent,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  item.message,
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        height: 1.32,
                                                      ),
                                                ),
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 8,
                                                  runSpacing: 4,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 7,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: accent.withValues(
                                                          alpha: 0.12,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              99,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        item.target.label,
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: accent,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      _formatRelativeTime(
                                                        item.createdAt,
                                                      ),
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        color: theme
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            key: ValueKey(
                                              'notif_delete_${item.id}',
                                            ),
                                            tooltip: 'Delete notification',
                                            visualDensity:
                                                VisualDensity.compact,
                                            onPressed: () =>
                                                service.deleteNotification(
                                                  item.id,
                                                ),
                                            icon: Icon(
                                              Icons.close_rounded,
                                              size: 18,
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (item.actionType == 'member_request' &&
                                          item.memberRequestId != null) ...[
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            FilledButton.icon(
                                              key: ValueKey(
                                                'notif_accept_${item.memberRequestId}',
                                              ),
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    const Color(0xFF059669),
                                                foregroundColor: Colors.white,
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                              onPressed: () =>
                                                  MemberLinkService.instance
                                                      .acceptRequest(
                                                        item.memberRequestId!,
                                                      ),
                                              icon: const Icon(
                                                Icons.check_rounded,
                                                size: 16,
                                              ),
                                              label: const Text('Accept'),
                                            ),
                                            OutlinedButton.icon(
                                              key: ValueKey(
                                                'notif_reject_${item.memberRequestId}',
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    const Color(0xFFDC2626),
                                                side: const BorderSide(
                                                  color: Color(0xFFDC2626),
                                                ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                              onPressed: () =>
                                                  MemberLinkService.instance
                                                      .rejectRequest(
                                                        item.memberRequestId!,
                                                      ),
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 16,
                                              ),
                                              label: const Text('Reject'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
