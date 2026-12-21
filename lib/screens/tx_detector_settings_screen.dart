import 'package:material_ui/material_ui.dart';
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
  });

  @override
  State<TxDetectorSettingsScreen> createState() =>
      _TxDetectorSettingsScreenState();
}

class _TxDetectorSettingsScreenState extends State<TxDetectorSettingsScreen> {
  final AndroidTxDetectorService _detector = AndroidTxDetectorService.instance;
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
    _load();
  }

  @override
  void dispose() {
    _sampleCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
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
        const SnackBar(
          content: Text(
            'Ignored: either not a valid debit/credit message, app channel is disabled, or duplicate.',
          ),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = _permStatus;

    return Scaffold(
      backgroundColor: widget.palette.background,
      appBar: AppBar(
        backgroundColor: widget.palette.background,
        elevation: 0,
        title: const Text('SMS & Notification Auto-Detect'),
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
                    child: const Text(
                      'Live SMS BroadcastReceiver & NotificationListenerService run natively on Android. You can configure app rules and test the 3-option detection workflow below.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Enable Auto-Detection',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Detect eligible Bank SMS & payment notifications automatically',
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
                        title: const Text('Android SMS Permission'),
                        subtitle: Text(
                          status?.isAndroid == true
                              ? (status!.smsGranted
                                    ? 'Granted — listening for bank debit/credit SMS'
                                    : 'Tap to grant RECEIVE_SMS / READ_SMS permission')
                              : 'Available on Android builds',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing:
                            status?.isAndroid == true && !status!.smsGranted
                            ? FilledButton.tonal(
                                onPressed: () async {
                                  await _detector.requestSmsPermission();
                                  await _load();
                                },
                                child: const Text('Grant'),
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
                        title: const Text('Payment App Notification Access'),
                        subtitle: Text(
                          status?.isAndroid == true
                              ? (status!.notificationAccessGranted
                                    ? 'Enabled in Android Notification Access'
                                    : 'Enable MyMoney inside Android Notification Access')
                              : 'Available on Android builds',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: status?.isAndroid == true
                            ? OutlinedButton(
                                onPressed: () async {
                                  await _detector
                                      .openNotificationListenerSettings();
                                },
                                child: const Text('Settings'),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Per-App & Channel Controls',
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
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    children: AndroidTxDetectorService.supportedApps.map((app) {
                      return SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(app),
                        value: _appPrefs[app] ?? true,
                        onChanged: (v) async {
                          await _detector.setAppEnabled(app, v);
                          await _load();
                        },
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Test Detection Prompt',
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
                    color: widget.palette.card,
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
                        decoration: const InputDecoration(
                          labelText: 'Source App / SMS',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'sms',
                            child: Text('Bank SMS'),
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
                        decoration: const InputDecoration(
                          labelText: 'Sample SMS / Notification Body',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _simulateMessage,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Parse & Show 3-Option Popup'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Recent Detection History (${_history.length})',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: widget.palette.accent,
                  ),
                ),
                const SizedBox(height: 8),
                if (_history.isEmpty)
                  const Text('No SMS or notification alerts recorded yet.')
                else
                  ..._history.map(
                    (h) => Card(
                      color: widget.palette.card,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          '${h.merchant} • ${CurrencyFormatter.formatSigned(h.amount, isIncome: h.isIncome, currency: widget.currency)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${h.sourceApp} • ${h.paymentMethod} • Status: ${h.status}',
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
