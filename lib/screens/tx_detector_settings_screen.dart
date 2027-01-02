import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/models/finance_account.dart';
import 'package:mymoney/services/android_tx_detector_service.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/currency_formatter.dart';
import 'package:mymoney/widgets/detected_transaction_dialog.dart';

class TxDetectorSettingsScreen extends StatefulWidget {
  final ThemePalette palette;
  final List<FinanceAccount> accounts;
  final Future<void> Function({
    required String title,
    required String category,
    required String method,
    required double amount,
    required bool isIncome,
    String? accountId,
  })
  onSaveTransaction;
  final String currency;

  const TxDetectorSettingsScreen({
    super.key,
    required this.palette,
    required this.accounts,
    required this.onSaveTransaction,
    this.currency = '₹',
    this.isWebOverride,
  });

  @visibleForTesting
  final bool? isWebOverride;

  @override
  State<TxDetectorSettingsScreen> createState() =>
      _TxDetectorSettingsScreenState();
}

class _TxDetectorSettingsScreenState extends State<TxDetectorSettingsScreen> {
  final AndroidTxDetectorService _detector = AndroidTxDetectorService.instance;
  bool get _isWeb => widget.isWebOverride ?? kIsWeb;
  final DetectedNotificationRepository _repo = DetectedNotificationRepository();
  final TextEditingController _sampleCtrl = TextEditingController(
    text:
        'Rs.349.00 debited from A/c XX4821 on 18-12 to SWIGGY via UPI Ref 1234',
  );

  DetectorPermissionStatus? _permStatus;
  Map<String, bool> _appPrefs = {};
  List<DetectedTransactionCandidate> _history = [];
  bool _loading = true;
  String _sampleSource = 'sms';

  @override
  void initState() {
    super.initState();
    if (_isWeb) {
      _loading = false;
      return;
    }
    _load();
  }

  @override
  void dispose() {
    _sampleCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isWeb) return;
    setState(() => _loading = true);
    final status = await _detector.getPermissionStatus();
    final appPrefs = await _detector.getAppPreferences();
    final history = await _repo.getHistory();
    if (!mounted) return;
    setState(() {
      _permStatus = status;
      _appPrefs = appPrefs;
      _history = history;
      _loading = false;
    });
  }

  Future<void> _simulateMessage() async {
    if (_isWeb) return;
    final text = _sampleCtrl.text.trim();
    if (text.isEmpty) return;
    final candidate = await _detector.ingestRawMessage(
      rawText: text,
      sourcePackage: _sampleSource,
      emitToStream: false,
    );
    if (!mounted) return;
    if (candidate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).txDetectorIgnoredMessage),
        ),
      );
      await _load();
      return;
    }

    await handleDetectedTransactionPrompt(
      context: context,
      candidate: candidate,
      accounts: widget.accounts,
      cardColor: widget.palette.card,
      onSaveTransaction: widget.onSaveTransaction,
      repository: _repo,
      currency: widget.currency,
    );
    await _load();
  }

  String _localizedStatus(AppLocalizations l10n, String status) =>
      switch (status) {
        'pending' => l10n.txDetectorStatusPending,
        'auto_fed' => l10n.txDetectorStatusAutoFed,
        'edited_saved' => l10n.txDetectorStatusEditedSaved,
        'ignored' => l10n.txDetectorStatusIgnored,
        'merged' => l10n.txDetectorStatusMerged,
        _ => status,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    if (_isWeb) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.txDetectorTitle)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.security_rounded,
                    size: 52,
                    color: widget.palette.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Permissions & SMS Auto-Detect are not available on Web',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'SMS and notification permission controls are only supported on the MyMoney Android app.',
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
    final status = _permStatus;

    final liquidGlass = LiquidGlassScope.of(context);
    return Scaffold(
      backgroundColor: liquidGlass
          ? Colors.transparent
          : widget.palette.background,
      appBar: AppBar(
        backgroundColor: liquidGlass ? null : widget.palette.background,
        elevation: 0,
        title: Text(l10n.txDetectorTitle),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                if (status != null && !status.isAndroid)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: widget.palette.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      l10n.txDetectorDesktopNotice,
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: liquidGlass
                        ? widget.palette.card.withValues(
                            alpha: theme.brightness == Brightness.dark
                                ? 0.24
                                : 0.28,
                          )
                        : widget.palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            l10n.txDetectorEnableTitle,
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            l10n.txDetectorEnableSubtitle,
                            style: TextStyle(fontSize: 12),
                          ),
                          value: status?.masterEnabled ?? true,
                          onChanged: (v) async {
                            await _detector.setMasterEnabled(v);
                            await _load();
                          },
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            status?.smsGranted == true
                                ? Icons.check_circle
                                : Icons.sms_outlined,
                            color: status?.smsGranted == true
                                ? const Color(0xFF10B981)
                                : widget.palette.accent,
                          ),
                          title: Text(l10n.txDetectorSmsPermissionTitle),
                          subtitle: Text(
                            status?.isAndroid == true
                                ? (status!.smsGranted
                                      ? l10n.txDetectorSmsPermissionGranted
                                      : l10n.txDetectorSmsPermissionPrompt)
                                : l10n.txDetectorAvailableOnAndroid,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing:
                              status?.isAndroid == true && !status!.smsGranted
                              ? FilledButton.tonal(
                                  onPressed: () async {
                                    await _detector.requestSmsPermission();
                                    await _load();
                                  },
                                  child: Text(l10n.txDetectorGrantButton),
                                )
                              : null,
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            status?.notificationAccessGranted == true
                                ? Icons.check_circle
                                : Icons.notifications_outlined,
                            color: status?.notificationAccessGranted == true
                                ? const Color(0xFF10B981)
                                : widget.palette.accent,
                          ),
                          title: Text(l10n.txDetectorNotificationAccessTitle),
                          subtitle: Text(
                            status?.isAndroid == true
                                ? (status!.notificationAccessGranted
                                      ? l10n.txDetectorNotificationAccessEnabled
                                      : l10n.txDetectorNotificationAccessPrompt)
                                : l10n.txDetectorAvailableOnAndroid,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: status?.isAndroid == true
                              ? OutlinedButton(
                                  onPressed: () async {
                                    await _detector
                                        .openNotificationListenerSettings();
                                  },
                                  child: Text(l10n.txDetectorSettingsButton),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.txDetectorAppChannelControls,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: widget.palette.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: liquidGlass
                        ? widget.palette.card.withValues(
                            alpha: theme.brightness == Brightness.dark
                                ? 0.24
                                : 0.28,
                          )
                        : widget.palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      children: AndroidTxDetectorService.supportedApps.map((
                        app,
                      ) {
                        return SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            app == 'Bank SMS' ? l10n.txDetectorBankSms : app,
                          ),
                          value: _appPrefs[app] ?? true,
                          onChanged: (v) async {
                            await _detector.setAppEnabled(app, v);
                            await _load();
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.txDetectorTestPrompt,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: widget.palette.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: liquidGlass
                        ? widget.palette.card.withValues(
                            alpha: theme.brightness == Brightness.dark
                                ? 0.24
                                : 0.28,
                          )
                        : widget.palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _sampleSource,
                        decoration: InputDecoration(
                          labelText: l10n.txDetectorSourceAppSmsLabel,
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'sms',
                            child: Text(l10n.txDetectorBankSms),
                          ),
                          DropdownMenuItem(
                            value: 'com.google.android.apps.nbu.paisa.user',
                            child: Text('GPay'),
                          ),
                          DropdownMenuItem(
                            value: 'com.phonepe.app',
                            child: Text('PhonePe'),
                          ),
                          DropdownMenuItem(
                            value: 'net.one97.paytm',
                            child: Text('Paytm'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _sampleSource = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _sampleCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: l10n.txDetectorSampleBodyLabel,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _simulateMessage,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(l10n.txDetectorParsePromptButton),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  l10n.txDetectorRecentHistory(_history.length),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: widget.palette.accent,
                  ),
                ),
                const SizedBox(height: 8),
                if (_history.isEmpty)
                  Text(l10n.txDetectorNoHistory)
                else
                  ..._history.map(
                    (h) => Card(
                      color: liquidGlass ? null : widget.palette.card,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          '${h.merchant} • ${CurrencyFormatter.formatSigned(h.amount, isIncome: h.isIncome, currency: widget.currency)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${h.sourceApp} • ${h.paymentMethod} • ${l10n.txDetectorHistoryStatus(_localizedStatus(l10n, h.status))}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
