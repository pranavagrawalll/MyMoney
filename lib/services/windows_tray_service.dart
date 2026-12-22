import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

/// Lightweight Windows System Tray quick-access menu.
/// Strictly guarded for Windows; safe no-op on Android, iOS, macOS, Linux, Web.
class WindowsTrayService {
  WindowsTrayService._();

  static final WindowsTrayService instance = WindowsTrayService._();

  bool _initialized = false;
  TrayIcon? _trayIcon;
  Menu? _menu;
  MenuItem? _balanceItem;
  ListenerId? _menuListenerId;
  void Function(WidgetDeepLink link)? _onDeepLink;
  void Function()? _onQuit;

  static bool get isSupported => !kIsWeb && Platform.isWindows;

  Future<void> initialize({
    required void Function(WidgetDeepLink link) onDeepLink,
    void Function()? onQuit,
  }) async {
    _onDeepLink = onDeepLink;
    _onQuit = onQuit;
    if (!isSupported || _initialized) return;

    try {
      if (!TrayManager.instance.isSupported()) return;

      final trayIcon = TrayIcon.create();
      if (trayIcon == null) return;
      _trayIcon = trayIcon;
      trayIcon.setTooltip('MyMoney — Quick Access');
      trayIcon.setContextMenuTrigger(ContextMenuTrigger.rightClicked);

      _rebuildMenu(WidgetSyncService.instance.latestSnapshot.value);
      trayIcon.setVisible(true);

      WidgetSyncService.instance.latestSnapshot.addListener(_onSnapshotChanged);
      _initialized = true;
    } catch (error) {
      debugPrint('WindowsTrayService init skipped: $error');
    }
  }

  void _onSnapshotChanged() {
    if (!isSupported || !_initialized) return;
    _updateSnapshot(WidgetSyncService.instance.latestSnapshot.value);
  }

  void _updateSnapshot(WidgetSnapshot? snapshot) {
    if (!isSupported) return;
    final label = snapshot == null
        ? 'Balance: —'
        : 'Balance: ${snapshot.currencySymbol}${_formatAmount(snapshot.totalBalance)}';
    _balanceItem?.label = label;
    _trayIcon?.setTooltip(
      snapshot == null
          ? 'MyMoney — Quick Access'
          : 'MyMoney • $label',
    );
  }

  void _rebuildMenu(WidgetSnapshot? snapshot) {
    final menu = Menu.create();
    if (menu == null) return;

    final balanceLabel = snapshot == null
        ? 'Balance: —'
        : 'Balance: ${snapshot.currencySymbol}${_formatAmount(snapshot.totalBalance)}';

    final headerItem = MenuItem.createWithLabelAndType(
      balanceLabel,
      MenuItemType.normal,
    );
    headerItem?.isEnabled = false;
    _balanceItem = headerItem;

    final addExpense = MenuItem.createWithLabelAndType(
      '+ Add Expense',
      MenuItemType.normal,
    );
    final addIncome = MenuItem.createWithLabelAndType(
      '+ Add Income',
      MenuItemType.normal,
    );
    final addTransfer = MenuItem.createWithLabelAndType(
      'Transfer Funds',
      MenuItemType.normal,
    );
    final markets = MenuItem.createWithLabelAndType(
      'Live Market Rates',
      MenuItemType.normal,
    );
    final analytics = MenuItem.createWithLabelAndType(
      'Analytics & Summary',
      MenuItemType.normal,
    );
    final calculator = MenuItem.createWithLabelAndType(
      'Smart Calculator',
      MenuItemType.normal,
    );
    final openApp = MenuItem.createWithLabelAndType(
      'Open MyMoney',
      MenuItemType.normal,
    );
    final quitItem = MenuItem.createWithLabelAndType(
      'Quit MyMoney',
      MenuItemType.normal,
    );

    menu.addItem(headerItem);
    menu.addSeparator();
    menu.addItem(addExpense);
    menu.addItem(addIncome);
    menu.addItem(addTransfer);
    menu.addSeparator();
    menu.addItem(markets);
    menu.addItem(analytics);
    menu.addItem(calculator);
    menu.addSeparator();
    menu.addItem(openApp);
    menu.addItem(quitItem);

    final actionById = <MenuItemId, VoidCallback>{
      if (addExpense != null)
        addExpense.id: () => _dispatchDeepLink(WidgetDeepLinkTarget.addExpense),
      if (addIncome != null)
        addIncome.id: () => _dispatchDeepLink(WidgetDeepLinkTarget.addIncome),
      if (addTransfer != null)
        addTransfer.id: () =>
            _dispatchDeepLink(WidgetDeepLinkTarget.addTransfer),
      if (markets != null)
        markets.id: () => _dispatchDeepLink(WidgetDeepLinkTarget.markets),
      if (analytics != null)
        analytics.id: () => _dispatchDeepLink(WidgetDeepLinkTarget.analytics),
      if (calculator != null)
        calculator.id: () => _dispatchDeepLink(WidgetDeepLinkTarget.calculator),
      if (openApp != null) openApp.id: _bringWindowToFront,
      if (quitItem != null) quitItem.id: () => _onQuit?.call(),
    };

    final previousListener = _menuListenerId;
    if (previousListener != null) {
      _menu?.removeListener(previousListener);
    }
    _menuListenerId = menu.addListener((event) {
      if (event is MenuItemClickedEvent) {
        actionById[event.itemId]?.call();
      }
    });

    _menu = menu;
    _trayIcon?.setContextMenu(menu);
  }

  void _bringWindowToFront() {
    try {
      final window = WindowManager.instance.getCurrent();
      window?.show();
      window?.restore();
      window?.focus();
    } catch (error) {
      debugPrint('WindowsTrayService bringWindowToFront skipped: $error');
    }
  }

  void _dispatchDeepLink(WidgetDeepLinkTarget target) {
    _bringWindowToFront();
    final uri = WidgetDeepLink.uriFor(target);
    _onDeepLink?.call(WidgetDeepLink(target: target, uri: uri));
  }

  String _formatAmount(double amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 10000000) {
      return '$sign${(abs / 10000000).toStringAsFixed(2)}Cr';
    }
    if (abs >= 100000) {
      return '$sign${(abs / 100000).toStringAsFixed(2)}L';
    }
    return '$sign${abs.toStringAsFixed(0)}';
  }

  void dispose() {
    if (!_initialized) return;
    WidgetSyncService.instance.latestSnapshot.removeListener(_onSnapshotChanged);
    final listenerId = _menuListenerId;
    if (listenerId != null) {
      _menu?.removeListener(listenerId);
    }
    _menuListenerId = null;
    _balanceItem = null;
    _menu?.dispose();
    _menu = null;
    _trayIcon?.dispose();
    _trayIcon = null;
    _initialized = false;
  }
}
