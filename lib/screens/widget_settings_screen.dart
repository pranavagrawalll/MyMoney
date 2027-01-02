import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/services/amount_visibility_service.dart';
import 'package:mymoney/services/widget_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';

class WidgetSettingsScreen extends StatefulWidget {
  final ThemePalette palette;
  final Future<WidgetSnapshot?> Function() onRefreshNow;
  final void Function(WidgetDeepLink link)? onTriggerDeepLink;

  const WidgetSettingsScreen({
    super.key,
    required this.palette,
    required this.onRefreshNow,
    this.onTriggerDeepLink,
    this.isWebOverride,
  });

  @visibleForTesting
  final bool? isWebOverride;

  @override
  State<WidgetSettingsScreen> createState() => _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends State<WidgetSettingsScreen> {
  static const Color _emerald = Color(0xFF064635);
  static const MethodChannel _widgetsChannel = MethodChannel('mymoney/widgets');

  bool get _isWeb => widget.isWebOverride ?? kIsWeb;

  bool _autoSync = true;
  List<String> _selectedSymbols = List<String>.from(
    WidgetSyncService.defaultMarketSymbols,
  );
  DateTime? _lastSyncedAt;
  bool _loading = true;
  bool _refreshing = false;
  bool _pinning = false;
  String _selectedWidgetKey = 'quick_balance';
  WidgetCustomization _customization = const WidgetCustomization();

  static const _themeOptions = <({String id, Color bg, Color fg})>[
    (id: 'emerald', bg: Color(0xFF064635), fg: Colors.white),
    (id: 'midnight', bg: Color(0xFF0F172A), fg: Colors.white),
    (id: 'minimal_white', bg: Color(0xFFF8FAFC), fg: Color(0xFF064635)),
    (id: 'amber', bg: Color(0xFF92400E), fg: Colors.white),
    (id: 'ocean', bg: Color(0xFF0C4A6E), fg: Colors.white),
  ];

  static const _visualPresets = <({String id, List<Color> colors})>[
    (
      id: 'emerald_aurora',
      colors: [Color(0xFF064635), Color(0xFF0F766E), Color(0xFF159B70)],
    ),
    (
      id: 'sunset_mesh',
      colors: [Color(0xFF7C2D12), Color(0xFFC2410C), Color(0xFFF59E0B)],
    ),
    (
      id: 'minimal_grid',
      colors: [Color(0xFF1E293B), Color(0xFF334155), Color(0xFF475569)],
    ),
    (
      id: 'night_horizon',
      colors: [Color(0xFF0F172A), Color(0xFF1E3A5F), Color(0xFF064635)],
    ),
  ];

  String _themeLabel(AppLocalizations l10n, String id) => switch (id) {
    'emerald' => l10n.widgetThemeEmerald,
    'midnight' => l10n.widgetThemeMidnight,
    'minimal_white' => l10n.widgetThemeMinimalWhite,
    'amber' => l10n.widgetThemeAmber,
    'ocean' => l10n.widgetThemeOcean,
    _ => id,
  };

  String _visualPresetLabel(AppLocalizations l10n, String id) => switch (id) {
    'emerald_aurora' => l10n.widgetPresetEmeraldAurora,
    'sunset_mesh' => l10n.widgetPresetSunsetMesh,
    'minimal_grid' => l10n.widgetPresetMinimalSlate,
    'night_horizon' => l10n.widgetPresetNightHorizon,
    _ => id,
  };

  @override
  void initState() {
    super.initState();
    if (_isWeb) {
      _loading = false;
      return;
    }
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    if (_isWeb) return;
    final service = WidgetSyncService.instance;
    final results = await Future.wait([
      service.isAutoSyncEnabled(),
      service.getSelectedMarketSymbols(),
      service.getLastSyncedAt(),
      service.getCustomization(),
    ]);
    if (!mounted) return;
    setState(() {
      _autoSync = results[0] as bool;
      _selectedSymbols = List<String>.from(results[1] as List<String>);
      _lastSyncedAt = results[2] as DateTime?;
      _customization = (results[3] as WidgetCustomization).copyWith(
        hideBalance: AmountVisibilityService.instance.isHidden,
      );
      _loading = false;
    });
  }

  Future<void> _updateCustomization(WidgetCustomization next) async {
    if (_isWeb) return;
    final prevHide = _customization.hideBalance;
    setState(() => _customization = next);
    await WidgetSyncService.instance.saveCustomization(
      next,
      syncAppPrivacy: prevHide != next.hideBalance,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: Duration(seconds: 2),
          content: Text(AppLocalizations.of(context).widgetStyleSavedSynced),
        ),
      );
    }
  }

  /// Toggles widget balance visibility. Hiding is always instant; unhiding
  /// requires Passkey / Biometrics or App Password when enabled and configured.
  Future<void> _toggleWidgetBalanceVisibility() async {
    if (!_customization.hideBalance) {
      await _updateCustomization(_customization.copyWith(hideBalance: true));
      return;
    }
    if (_customization.requireAuthToUnhide) {
      final verified = await _verifyPasskeyOrAppPasswordForWidget();
      if (!verified) return;
    }
    await _updateCustomization(_customization.copyWith(hideBalance: false));
  }

  Future<bool> _verifyPasskeyOrAppPasswordForWidget() async {
    final lock = AppLockService.instance;
    if (lock.isSupported && lock.isEnabled) {
      final ok = await lock.verifyDevicePasskey(
        reason: 'Verify with Passkey / Biometrics to unhide widget amounts',
      );
      if (ok) return true;
    }
    if (!lock.hasAppPassword) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Set up an App Password or Passkey in Account Security to lock widget unhiding.',
            ),
          ),
        );
      }
      return true;
    }
    if (!mounted) return false;
    final ctrl = TextEditingController();
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          key: const ValueKey('widget_unhide_auth_dialog'),
          title: const Row(
            children: [
              Icon(Icons.lock_outline_rounded),
              SizedBox(width: 8),
              Expanded(child: Text('Verify to Unhide Amounts')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your App Password / PIN or use Passkey / Biometrics to reveal masked widget balances.',
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('widget_unhide_password_field'),
                controller: ctrl,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'App Password / PIN',
                  errorText: error,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) async {
                  final match = await lock.checkAppPassword(ctrl.text);
                  if (match && ctx.mounted) {
                    Navigator.of(ctx).pop(true);
                  } else {
                    setModalState(() => error = 'Incorrect App Password.');
                  }
                },
              ),
            ],
          ),
          actions: [
            if (lock.isSupported)
              TextButton.icon(
                onPressed: () async {
                  final bioOk = await lock.verifyDevicePasskey(
                    reason: 'Verify to unhide widget amounts',
                  );
                  if (bioOk && ctx.mounted) Navigator.of(ctx).pop(true);
                },
                icon: const Icon(Icons.fingerprint_rounded, size: 18),
                label: const Text('Passkey'),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('widget_unhide_verify_btn'),
              onPressed: () async {
                final match = await lock.checkAppPassword(ctrl.text);
                if (match && ctx.mounted) {
                  Navigator.of(ctx).pop(true);
                } else {
                  setModalState(() => error = 'Incorrect App Password.');
                }
              },
              child: const Text('Unhide'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    return ok == true;
  }

  Future<void> _pickGalleryBackground() async {
    try {
      final files = await AppLockService.instance.runWithExternalPickerGuard(
        () => FilePicker.pickFiles(type: FileType.image),
      );
      if (files.isEmpty) return;
      final path = files.first.path;
      if (path == null || path.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).galleryImageSelected),
          ),
        );
        return;
      }
      await _updateCustomization(
        _customization.copyWith(
          backgroundStyle: 'gallery',
          backgroundImagePath: path,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).couldNotOpenGallery),
        ),
      );
    }
  }

  Future<void> _toggleAutoSync(bool value) async {
    if (_isWeb) return;
    setState(() => _autoSync = value);
    await WidgetSyncService.instance.setAutoSyncEnabled(value);
  }

  Future<void> _toggleSymbol(String symbol) async {
    if (_isWeb) return;
    final next = List<String>.from(_selectedSymbols);
    if (next.contains(symbol)) {
      if (next.length <= 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).keepOneMarketSymbol),
          ),
        );
        return;
      }
      next.remove(symbol);
    } else {
      if (next.length >= 4) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).maxFourMarketSymbols),
          ),
        );
        return;
      }
      next.add(symbol);
    }
    setState(() => _selectedSymbols = next);
    await WidgetSyncService.instance.setSelectedMarketSymbols(next);
    await _refreshNow(silent: true);
  }

  Future<void> _refreshNow({bool silent = false}) async {
    if (_isWeb || _refreshing) return;
    setState(() => _refreshing = true);
    try {
      final snapshot = await widget.onRefreshNow();
      final lastSynced = await WidgetSyncService.instance.getLastSyncedAt();
      if (!mounted) return;
      setState(() {
        _lastSyncedAt = lastSynced ?? snapshot?.updatedAt ?? DateTime.now();
      });
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).widgetsRefreshedLatest),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)
                .couldNotRefreshWidgets(error.toString()),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _handleAddToHomeScreen() async {
    if (_isWeb || _pinning) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      setState(() => _pinning = true);
      try {
        final supported =
            await _widgetsChannel.invokeMethod<bool>('isRequestPinSupported') ??
            false;
        if (!supported) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).widgetDirectPinUnsupported,
              ),
            ),
          );
          return;
        }
        final ok =
            await _widgetsChannel.invokeMethod<bool>('requestPinWidget', {
              'widget': _selectedWidgetKey,
            }) ??
            false;
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? AppLocalizations.of(context).confirmWidgetPinPrompt
                  : AppLocalizations.of(context).couldNotOpenWidgetPinPrompt,
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).widgetPinFailed(e.toString()),
            ),
          ),
        );
      } finally {
        if (mounted) setState(() => _pinning = false);
      }
      return;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await _showIosWidgetGuide();
      return;
    }

    await _showDesktopWidgetGuide();
  }

  Future<void> _showIosWidgetGuide() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).addToIosHomeScreen,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: _emerald,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppLocalizations.of(context).iosPinRestrictionNotice,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _guideStep(
                  '1',
                  AppLocalizations.of(context).iosWidgetGuideStepOne,
                ),
                const SizedBox(height: 10),
                _guideStep(
                  '2',
                  AppLocalizations.of(context).iosWidgetGuideStepTwo,
                ),
                const SizedBox(height: 10),
                _guideStep(
                  '3',
                  AppLocalizations.of(context).iosWidgetGuideStepThree,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _refreshNow();
                    },
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(AppLocalizations.of(context).syncWidgetDataNow),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showDesktopWidgetGuide() async {
    final isMac = !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMac
                      ? AppLocalizations.of(context).macWidgetGuideTitle
                      : AppLocalizations.of(context).windowsWidgetGuideTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: _emerald,
                  ),
                ),
                const SizedBox(height: 12),
                _guideStep(
                  '1',
                  isMac
                      ? AppLocalizations.of(context).macWidgetGuideStepOne
                      : AppLocalizations.of(context).windowsWidgetGuideStepOne,
                ),
                const SizedBox(height: 10),
                _guideStep(
                  '2',
                  isMac
                      ? AppLocalizations.of(context).macWidgetGuideStepTwo
                      : AppLocalizations.of(context).windowsWidgetGuideStepTwo,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _refreshNow();
                    },
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(AppLocalizations.of(context).syncSnapshotNow),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _guideStep(String number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: _emerald,
          foregroundColor: Colors.white,
          child: Text(
            number,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13.5, height: 1.4),
          ),
        ),
      ],
    );
  }

  Widget _buildAddToHomeScreenCard(ThemeData theme) {
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    return Card(
      color: LiquidGlassScope.of(context) ? null : widget.palette.card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.widgets_rounded, color: _emerald),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAndroid
                        ? AppLocalizations.of(context).pinWidgetToHomeScreen
                        : isIos
                        ? AppLocalizations.of(context).addToIosHomeScreen
                        : AppLocalizations.of(context)
                              .quickAccessDesktopWidgets,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isAndroid
                  ? AppLocalizations.of(context).androidWidgetCardDescription
                  : isIos
                  ? AppLocalizations.of(context).iosWidgetCardDescription
                  : AppLocalizations.of(context).desktopWidgetCardDescription,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (isAndroid) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedWidgetKey,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).widgetTypeLabel,
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'quick_balance',
                    child: Text(
                      AppLocalizations.of(context).quickBalanceWidgetName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'monthly_summary',
                    child: Text(
                      AppLocalizations.of(context).monthlySummaryWidgetName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'market_rates',
                    child: Text(
                      AppLocalizations.of(context).liveMarketRatesWidgetName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'recent_transactions',
                    child: Text(
                      AppLocalizations.of(context).recentTransactions,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'budget_pulse',
                    child: Text(
                      'Budget Pulse (New)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'investment_snapshot',
                    child: Text(
                      'Investments Snapshot (Separate)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'lending_summary',
                    child: Text(
                      'Lending & Safekeeping Summary',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'quick_actions_bar',
                    child: Text(
                      'Quick Actions Strip (Expense / Income / Scan)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedWidgetKey = v);
                },
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _emerald,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _pinning ? null : _handleAddToHomeScreen,
                  icon: _pinning
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isAndroid
                              ? Icons.add_to_home_screen_rounded
                              : isIos
                              ? Icons.help_outline_rounded
                              : Icons.desktop_mac_outlined,
                          size: 18,
                        ),
                  label: Text(
                    isAndroid
                        ? AppLocalizations.of(context).addToHomeScreen
                        : isIos
                        ? AppLocalizations.of(context).addToIosHomeScreen
                        : AppLocalizations.of(context).showSetupGuide,
                  ),
                ),
                if (isIos)
                  OutlinedButton.icon(
                    onPressed: _refreshing ? null : () => _refreshNow(),
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text(AppLocalizations.of(context).syncWidgetDataNow),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return AppLocalizations.of(context).widgetNotSyncedYet;
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return AppLocalizations.of(context)
        .widgetSyncedAt('${local.day}/${local.month}/${local.year}', '$hh:$mm');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    if (_isWeb) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.widgetsQuickAccessTitle),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.widgets_outlined,
                    size: 52,
                    color: widget.palette.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Home Screen Widgets are not available on Web',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use the MyMoney Android, iOS, macOS, or Windows app to configure and sync home screen widgets.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).widgetsQuickAccessTitle),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ValueListenableBuilder<WidgetSnapshot?>(
              valueListenable: WidgetSyncService.instance.latestSnapshot,
              builder: (context, snapshot, _) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                  children: [
                    _buildBrandHeroCard(snapshot),
                    const SizedBox(height: 14),
                    _buildAddToHomeScreenCard(theme),
                    const SizedBox(height: 14),
                    Card(
                      color: LiquidGlassScope.of(context) ? null : widget.palette.card,
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: Text(
                              l10n.autoSyncWidgetsTitle,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(l10n.autoSyncWidgetsSubtitle),
                            value: _autoSync,
                            onChanged: _toggleAutoSync,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.sync_rounded,
                              color: _emerald,
                            ),
                            title: Text(
                              l10n.lastSyncedLabel,
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(_formatTimestamp(_lastSyncedAt)),
                            trailing: FilledButton.icon(
                              onPressed: _refreshing
                                  ? null
                                  : () => _refreshNow(),
                              style: FilledButton.styleFrom(
                                backgroundColor: _emerald,
                                foregroundColor: Colors.white,
                              ),
                              icon: _refreshing
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(
                                _refreshing
                                    ? l10n.syncingLabel
                                    : l10n.refreshLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _buildCustomizationCard(theme),
                    const SizedBox(height: 18),
                    Text(
                      l10n.marketWatchSymbolsTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.marketWatchSymbolsSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: WidgetSyncService.availableMarketSymbols.map((
                        option,
                      ) {
                        final selected = _selectedSymbols.contains(
                          option.symbol,
                        );
                        return FilterChip(
                          label: Text(option.label),
                          selected: selected,
                          selectedColor: _emerald.withValues(alpha: 0.16),
                          checkmarkColor: _emerald,
                          onSelected: (_) => _toggleSymbol(option.symbol),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.quickActionDeepLinksTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.quickActionDeepLinksSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _deepLinkChip(
                          l10n.addExpense,
                          Icons.remove_circle_outline,
                          WidgetDeepLinkTarget.addExpense,
                        ),
                        _deepLinkChip(
                          l10n.addIncome,
                          Icons.add_circle_outline,
                          WidgetDeepLinkTarget.addIncome,
                        ),
                        _deepLinkChip(
                          l10n.transferLabel,
                          Icons.swap_horiz_rounded,
                          WidgetDeepLinkTarget.addTransfer,
                        ),
                        _deepLinkChip(
                          l10n.marketsLabel,
                          Icons.show_chart_rounded,
                          WidgetDeepLinkTarget.markets,
                        ),
                        _deepLinkChip(
                          l10n.analyticsLabel,
                          Icons.insights_rounded,
                          WidgetDeepLinkTarget.analytics,
                        ),
                        _deepLinkChip(
                          l10n.calculatorLabel,
                          Icons.calculate_outlined,
                          WidgetDeepLinkTarget.calculator,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildPlatformInfoCard(theme),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildCustomizationCard(ThemeData theme) {
    return Card(
      color: LiquidGlassScope.of(context) ? null : widget.palette.card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context).customizeAppearanceTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppLocalizations.of(context).customizeAppearanceDesc,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              AppLocalizations.of(context).colorThemeLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _themeOptions.map((opt) {
                final selected =
                    _customization.backgroundStyle == 'theme' &&
                    _customization.themeId == opt.id;
                return ChoiceChip(
                  avatar: CircleAvatar(
                    radius: 8,
                    backgroundColor: opt.bg,
                    child: opt.id == 'minimal_white'
                        ? const Icon(Icons.circle_outlined, size: 12)
                        : null,
                  ),
                  label: Text(
                    _themeLabel(AppLocalizations.of(context), opt.id),
                  ),
                  selected: selected,
                  onSelected: (_) => _updateCustomization(
                    _customization.copyWith(
                      themeId: opt.id,
                      backgroundStyle: 'theme',
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              AppLocalizations.of(context).visualBackgroundLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._visualPresets.map((preset) {
                  final selected =
                      _customization.backgroundStyle == 'visual' &&
                      _customization.visualPresetId == preset.id;
                  return ChoiceChip(
                    avatar: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: preset.colors),
                      ),
                    ),
                    label: Text(
                      _visualPresetLabel(
                        AppLocalizations.of(context),
                        preset.id,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) => _updateCustomization(
                      _customization.copyWith(
                        backgroundStyle: 'visual',
                        visualPresetId: preset.id,
                      ),
                    ),
                  );
                }),
                ActionChip(
                  avatar: const Icon(Icons.photo_library_outlined, size: 16),
                  label: Text(AppLocalizations.of(context).galleryPhotoLabel),
                  onPressed: _pickGalleryBackground,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                AppLocalizations.of(context).hideBalanceByDefault,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              subtitle: Text(
                AppLocalizations.of(context).hideBalanceByDefaultHint,
              ),
              value: _customization.hideBalance,
              onChanged: (v) =>
                  _updateCustomization(_customization.copyWith(hideBalance: v)),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                AppLocalizations.of(context).showMonthlySummaryLabel,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              value: _customization.showMonthlySummary,
              onChanged: (v) => _updateCustomization(
                _customization.copyWith(showMonthlySummary: v),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                AppLocalizations.of(context).showQuickActionButtons,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              value: _customization.showQuickActions,
              onChanged: (v) => _updateCustomization(
                _customization.copyWith(showQuickActions: v),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Require Passkey / App Password to Unhide',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              subtitle: const Text(
                'Masks widget balances instantly; asks for verification before showing.',
                style: TextStyle(fontSize: 12),
              ),
              value: _customization.requireAuthToUnhide,
              onChanged: (v) => _updateCustomization(
                _customization.copyWith(requireAuthToUnhide: v),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Compact Layout & Show Sparkline',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              value: _customization.compactMode,
              onChanged: (v) => _updateCustomization(
                _customization.copyWith(compactMode: v),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Show Mini Cashflow Sparkline',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              value: _customization.showSparkline,
              onChanged: (v) => _updateCustomization(
                _customization.copyWith(showSparkline: v),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final style in const ['rounded', 'soft', 'sharp'])
                  ChoiceChip(
                    label: Text(
                      style == 'rounded'
                          ? 'Rounded Corners'
                          : style == 'soft'
                          ? 'Soft Corners'
                          : 'Sharp Corners',
                    ),
                    selected: _customization.cornerStyle == style,
                    onSelected: (_) => _updateCustomization(
                      _customization.copyWith(cornerStyle: style),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandHeroCard(WidgetSnapshot? snapshot) {
    final activeTheme = _themeOptions.firstWhere(
      (t) => t.id == _customization.themeId,
      orElse: () => _themeOptions.first,
    );
    final activeVisual = _visualPresets.firstWhere(
      (p) => p.id == _customization.visualPresetId,
      orElse: () => _visualPresets.first,
    );
    final isLightMinimal =
        _customization.backgroundStyle == 'theme' &&
        _customization.themeId == 'minimal_white';
    final fg = isLightMinimal ? const Color(0xFF064635) : Colors.white;
    final fgMuted = isLightMinimal ? const Color(0xFF475569) : Colors.white70;

    final symbol = snapshot?.currencySymbol ?? '₹';
    final masked5 = '$symbol${AmountVisibilityService.buildCleanMask(length: 5)}';
    final masked4 = '$symbol${AmountVisibilityService.buildCleanMask(length: 4)}';
    final balanceText = _customization.hideBalance
        ? masked5
        : snapshot == null
        ? '₹0.00'
        : '${snapshot.currencySymbol}${snapshot.totalBalance.toStringAsFixed(2)}';
    final upiText = _customization.hideBalance
        ? masked4
        : '$symbol${(snapshot?.upiBalance ?? 0).toStringAsFixed(0)}';
    final cashText = _customization.hideBalance
        ? masked4
        : '$symbol${(snapshot?.cashBalance ?? 0).toStringAsFixed(0)}';
    final cardText = _customization.hideBalance
        ? masked4
        : '$symbol${(snapshot?.cardBalance ?? 0).toStringAsFixed(0)}';
    final incomeText = _customization.hideBalance
        ? masked4
        : snapshot == null
        ? '₹0'
        : '${snapshot.currencySymbol}${snapshot.monthlyIncome.toStringAsFixed(0)}';
    final expenseText = _customization.hideBalance
        ? masked4
        : snapshot == null
        ? '₹0'
        : '${snapshot.currencySymbol}${snapshot.monthlyExpense.toStringAsFixed(0)}';
    final savingsText = _customization.hideBalance
        ? masked4
        : snapshot == null
        ? '₹0'
        : '${snapshot.currencySymbol}${snapshot.netSavings.toStringAsFixed(0)}';
    final previewRadius = switch (_customization.cornerStyle) {
      'sharp' => 8.0,
      'soft' => 14.0,
      _ => 22.0,
    };

    return Container(
      padding: EdgeInsets.all(_customization.compactMode ? 13 : 18),
      decoration: BoxDecoration(
        color: _customization.backgroundStyle == 'visual'
            ? null
            : activeTheme.bg,
        gradient: _customization.backgroundStyle == 'visual'
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: activeVisual.colors,
              )
            : null,
        borderRadius: BorderRadius.circular(previewRadius),
        border: isLightMinimal
            ? Border.all(color: _emerald.withValues(alpha: 0.25))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MyMoneyLogo(size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).liveWidgetPreviewTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('widget_preview_eye_toggle'),
                tooltip: _customization.hideBalance
                    ? AppLocalizations.of(context).showBalanceLabel
                    : AppLocalizations.of(context).hideBalanceLabel,
                onPressed: _toggleWidgetBalanceVisibility,
                icon: Icon(
                  _customization.hideBalance
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: fgMuted,
                  size: 19,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context).totalBalanceBreakdownLabel,
            style: TextStyle(color: fgMuted, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            balanceText,
            style: TextStyle(
              color: fg,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _previewBreakdownPill(
                  'UPI',
                  upiText,
                  fg: fg,
                  fgMuted: fgMuted,
                  light: isLightMinimal,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _previewBreakdownPill(
                  'Cash',
                  cashText,
                  fg: fg,
                  fgMuted: fgMuted,
                  light: isLightMinimal,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _previewBreakdownPill(
                  'Card',
                  cardText,
                  fg: fg,
                  fgMuted: fgMuted,
                  light: isLightMinimal,
                ),
              ),
            ],
          ),
          if (_customization.showMonthlySummary) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                _miniMetric(
                  AppLocalizations.of(context).incomeLabel,
                  incomeText,
                  fg: fg,
                  fgMuted: fgMuted,
                ),
                _miniMetric(
                  AppLocalizations.of(context).expenseLabel,
                  expenseText,
                  fg: fg,
                  fgMuted: fgMuted,
                ),
                _miniMetric(
                  AppLocalizations.of(context).savingsLabel,
                  savingsText,
                  fg: fg,
                  fgMuted: fgMuted,
                ),
              ],
            ),
          ],
          if (_customization.showQuickActions) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _previewActionPill(
                    AppLocalizations.of(context).expenseAbbreviation,
                    fg: fg,
                    light: isLightMinimal,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _previewActionPill(
                    AppLocalizations.of(context).incomeAbbreviation,
                    fg: fg,
                    light: isLightMinimal,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _previewActionPill(
                    AppLocalizations.of(context).calculatorAbbreviation,
                    fg: fg,
                    light: isLightMinimal,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _previewBreakdownPill(
    String label,
    String value, {
    required Color fg,
    required Color fgMuted,
    required bool light,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: light
          ? _emerald.withValues(alpha: 0.08)
          : Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: fgMuted, fontSize: 10)),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );

  Widget _previewActionPill(
    String label, {
    required Color fg,
    required bool light,
  }) => Container(
    padding: const EdgeInsets.symmetric(vertical: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: light
          ? _emerald.withValues(alpha: 0.1)
          : Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );

  Widget _miniMetric(
    String label,
    String value, {
    Color fg = Colors.white,
    Color fgMuted = Colors.white70,
  }) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: fgMuted, fontSize: 11)),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ],
    ),
  );

  Widget _deepLinkChip(
    String label,
    IconData icon,
    WidgetDeepLinkTarget target,
  ) {
    return ActionChip(
      avatar: Icon(icon, size: 17, color: _emerald),
      label: Text(label),
      onPressed: () {
        final uri = WidgetDeepLink.uriFor(target);
        Navigator.of(context).pop();
        widget.onTriggerDeepLink?.call(
          WidgetDeepLink(target: target, uri: uri),
        );
      },
    );
  }

  Widget _buildPlatformInfoCard(ThemeData theme) {
    return Card(
      color: LiquidGlassScope.of(context) ? null : widget.palette.card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context).includedAcrossPlatforms,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppLocalizations.of(context).widgetPlatformAvailability,
              style: TextStyle(fontSize: 12.5, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
