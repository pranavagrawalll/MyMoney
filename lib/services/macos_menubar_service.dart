import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

/// Lightweight macOS Menu-Bar quick-access status item.
/// Strictly guarded for macOS; safe no-op on Android, iOS, Windows, Linux, Web.
class MacOsMenuBarService {
  MacOsMenuBarService._();

  static final MacOsMenuBarService instance = MacOsMenuBarService._();

  bool _initialized = false;
  TrayIcon? _trayIcon;
  Menu? _menu;
  MenuItem? _balanceItem;
  ListenerId? _menuListenerId;
  void Function(WidgetDeepLink link)? _onDeepLink;

  static bool get isSupported => !kIsWeb && Platform.isMacOS;

  Future<void> initialize({
    required void Function(WidgetDeepLink link) onDeepLink,
  }) async {
    _onDeepLink = onDeepLink;
    if (!isSupported || _initialized) return;

    try {
      if (!TrayManager.instance.isSupported()) return;

      final trayIcon = TrayIcon.create();
      if (trayIcon == null) return;
      _trayIcon = trayIcon;
      trayIcon.setTooltip('MyMoney — Quick Add & Balance');
      trayIcon.setContextMenuTrigger(ContextMenuTrigger.rightClicked);

      _rebuildMenu(WidgetSyncService.instance.latestSnapshot.value);
      trayIcon.setVisible(true);

      WidgetSyncService.instance.latestSnapshot.addListener(_onSnapshotChanged);
      _initialized = true;
    } catch (error) {
      debugPrint('MacOsMenuBarService init skipped: $error');
    }
  }

  void _onSnapshotChanged() {
    if (!isSupported || !_initialized) return;
    final snapshot = WidgetSyncService.instance.latestSnapshot.value;
    final label = _formatBalanceLine(snapshot);
    _balanceItem?.label = label;
    _trayIcon?.setTooltip('MyMoney • $label');
  }

  String _formatBalanceLine(WidgetSnapshot? snapshot) {
    if (snapshot == null) return 'Balance (Cash+Card+UPI): —';
    final sym = snapshot.currencySymbol;
    return 'Balance: $sym${snapshot.totalBalance.toStringAsFixed(0)}';
  }

  void _rebuildMenu(WidgetSnapshot? snapshot) {
    final menu = Menu.create();
    if (menu == null) return;

    final balanceItem = MenuItem.createWithLabelAndType(
      _formatBalanceLine(snapshot),
      MenuItemType.normal,
    );
    balanceItem?.isEnabled = false;
    _balanceItem = balanceItem;

    final quickAddExpense = MenuItem.createWithLabelAndType(
      '+ Quick Expense (e.g. ₹40 Chai)',
      MenuItemType.normal,
    );
    final quickAddIncome = MenuItem.createWithLabelAndType(
      '+ Quick Income',
      MenuItemType.normal,
    );
    final openMarkets = MenuItem.createWithLabelAndType(
      'Market Watch',
      MenuItemType.normal,
    );
    final openApp = MenuItem.createWithLabelAndType(
      'Open MyMoney',
      MenuItemType.normal,
    );

    menu.addItem(balanceItem);
    menu.addSeparator();
    menu.addItem(quickAddExpense);
    menu.addItem(quickAddIncome);
    menu.addSeparator();
    menu.addItem(openMarkets);
    menu.addItem(openApp);

    final actions = <MenuItemId, VoidCallback>{
      if (quickAddExpense != null)
        quickAddExpense.id: () => _dispatch(WidgetDeepLinkTarget.addExpense),
      if (quickAddIncome != null)
        quickAddIncome.id: () => _dispatch(WidgetDeepLinkTarget.addIncome),
      if (openMarkets != null)
        openMarkets.id: () => _dispatch(WidgetDeepLinkTarget.markets),
      if (openApp != null) openApp.id: _bringToFront,
    };

    final prev = _menuListenerId;
    if (prev != null) _menu?.removeListener(prev);
    _menuListenerId = menu.addListener((event) {
      if (event is MenuItemClickedEvent) {
        actions[event.itemId]?.call();
      }
    });

    _menu = menu;
    _trayIcon?.setContextMenu(menu);
  }

  void _bringToFront() {
    try {
      final win = WindowManager.instance.getCurrent();
      win?.show();
      win?.restore();
      win?.focus();
    } catch (_) {}
  }

  void _dispatch(WidgetDeepLinkTarget target) {
    _bringToFront();
    _onDeepLink?.call(
      WidgetDeepLink(target: target, uri: WidgetDeepLink.uriFor(target)),
    );
  }

  void dispose() {
    if (!_initialized) return;
    WidgetSyncService.instance.latestSnapshot.removeListener(_onSnapshotChanged);
    final id = _menuListenerId;
    if (id != null) _menu?.removeListener(id);
    _menuListenerId = null;
    _balanceItem = null;
    _menu?.dispose();
    _menu = null;
    _trayIcon?.dispose();
    _trayIcon = null;
    _initialized = false;
  }
}
