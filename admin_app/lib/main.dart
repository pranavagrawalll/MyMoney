import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_api.dart';

const _emerald = Color(0xff064635);
const _surface = Color(0xfff7faf8);
const _permissions = ['feedback', 'users', 'features', 'website', 'database'];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: const String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'https://sqfmybmrgkjygxnvwwyo.supabase.co',
    ),
    publishableKey: const String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: 'sb_publishable_f9tNCW-xh3MKtZyzZPBR7g_TNXAwiKp',
    ),
  );
  runApp(const MyMoneyAdminApp());
}

class MyMoneyAdminApp extends StatelessWidget {
  const MyMoneyAdminApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MyMoney Admin',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _emerald,
        brightness: Brightness.light,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: _surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: _emerald,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xffe6eee9)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xffdce7e0)),
        ),
      ),
    ),
    home: const _AdminGate(),
  );
}

enum _GateState { restoring, login, enrolling, verifying, dashboard, unauthorized }

class _AdminGate extends StatefulWidget {
  const _AdminGate();

  @override
  State<_AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<_AdminGate> {
  final _client = Supabase.instance.client;
  late final AdminApi _api = AdminApi(_client);
  _GateState _state = _GateState.restoring;
  Map<String, dynamic> _summary = {};
  String? _factorId;
  String? _setupUri;
  String? _setupSecret;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_client.auth.currentSession == null) {
      _state = _GateState.login;
    } else {
      unawaited(_validateAdmin());
    }
  }

  Future<void> _login(String email, String password) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
      await _validateAdmin();
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _validateAdmin() async {
    try {
      final result = Map<String, dynamic>.from(
        await _api.call('get_dashboard_summary') as Map,
      );
      final factors = await _client.auth.mfa.listFactors();
      final verified = factors.totp.where(
        (factor) => factor.status.toString().endsWith('verified'),
      );
      if (verified.isNotEmpty) {
        final factor = verified.first;
        final assurance = _client.auth.mfa.getAuthenticatorAssuranceLevel();
        if (assurance.currentLevel.toString().contains('aal2')) {
          _showDashboard(result);
        } else {
          final challenge = await _client.auth.mfa.challenge(factorId: factor.id);
          if (!mounted) return;
          setState(() {
            _summary = result;
            _factorId = factor.id;
            _state = _GateState.verifying;
            _error = null;
          });
          _challengeId = challenge.id;
        }
      } else {
        for (final factor in factors.totp) {
          await _client.auth.mfa.unenroll(factor.id);
        }
        final enrollment = await _client.auth.mfa.enroll(
          factorType: FactorType.totp,
          issuer: 'MyMoney Admin',
          friendlyName: 'MyMoney Admin Authenticator',
        );
        if (!mounted) return;
        setState(() {
          _summary = result;
          _factorId = enrollment.id;
          _setupUri = enrollment.totp?.uri;
          _setupSecret = enrollment.totp?.secret;
          _state = _GateState.enrolling;
          _error = null;
        });
      }
    } on AdminApiException catch (error) {
      await _rejectIfUnauthorized(error.message);
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _state = _GateState.login;
          _error = error.message;
        });
      }
    } catch (error) {
      await _rejectIfUnauthorized(error.toString());
    }
  }

  String? _challengeId;

  Future<void> _rejectIfUnauthorized(String message) async {
    if (message.toLowerCase().contains('unauthorized') ||
        message.toLowerCase().contains('active admin')) {
      await _client.auth.signOut();
      if (mounted) setState(() => _state = _GateState.unauthorized);
      return;
    }
    if (mounted) {
      setState(() {
        _state = _client.auth.currentSession == null
            ? _GateState.login
            : _GateState.verifying;
        _error = message;
      });
    }
  }

  void _showDashboard(Map<String, dynamic> summary) {
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _state = _GateState.dashboard;
      _error = null;
    });
  }

  Future<void> _verifyCode(String code) async {
    final factorId = _factorId;
    if (factorId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_challengeId == null) {
        final challenge = await _client.auth.mfa.challenge(factorId: factorId);
        _challengeId = challenge.id;
      }
      await _client.auth.mfa.verify(
        factorId: factorId,
        challengeId: _challengeId!,
        code: code,
      );
      await _client.auth.refreshSession();
      final result = Map<String, dynamic>.from(
        await _api.call('get_dashboard_summary') as Map,
      );
      _showDashboard(result);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    await _client.auth.signOut();
    if (!mounted) return;
    setState(() {
      _state = _GateState.login;
      _factorId = null;
      _setupUri = null;
      _setupSecret = null;
      _challengeId = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return switch (_state) {
      _GateState.restoring => const _CenteredProgress(),
      _GateState.login => _LoginScreen(onLogin: _login, busy: _busy, error: _error),
      _GateState.enrolling => _TotpScreen(
        enroll: true,
        uri: _setupUri,
        secret: _setupSecret,
        busy: _busy,
        error: _error,
        onVerify: _verifyCode,
        onLogout: _logout,
      ),
      _GateState.verifying => _TotpScreen(
        enroll: false,
        busy: _busy,
        error: _error,
        onVerify: _verifyCode,
        onLogout: _logout,
      ),
      _GateState.dashboard => _DashboardShell(
        api: _api,
        summary: _summary,
        email: _client.auth.currentUser?.email ?? '',
        onLogout: _logout,
      ),
      _GateState.unauthorized => _UnauthorizedScreen(onBack: _logout),
    };
  }
}

class _CenteredProgress extends StatelessWidget {
  const _CenteredProgress();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: CircularProgressIndicator(color: _emerald)),
  );
}

class _LoginScreen extends StatefulWidget {
  const _LoginScreen({required this.onLogin, required this.busy, this.error});

  final Future<void> Function(String, String) onLogin;
  final bool busy;
  final String? error;

  @override
  State<_LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<_LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.account_balance_wallet_rounded, color: _emerald, size: 42),
                  const SizedBox(height: 12),
                  Text('MyMoney Admin', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text('Sign in with your authorized administrator account.', textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.username], decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined))),
                  const SizedBox(height: 14),
                  TextField(controller: _password, obscureText: true, autofillHints: const [AutofillHints.password], onSubmitted: (_) => widget.onLogin(_email.text.trim(), _password.text), decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline_rounded))),
                  if (widget.error != null) ...[
                    const SizedBox(height: 12),
                    Text(widget.error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: _emerald, padding: const EdgeInsets.symmetric(vertical: 15)),
                    onPressed: widget.busy ? null : () => widget.onLogin(_email.text.trim(), _password.text),
                    child: widget.busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Secure sign in'),
                  ),
                  const SizedBox(height: 14),
                  const Text('Administrator access only. Public registration is disabled.', style: TextStyle(color: Colors.black54, fontSize: 12), textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _TotpScreen extends StatefulWidget {
  const _TotpScreen({
    required this.enroll,
    required this.busy,
    required this.onVerify,
    required this.onLogout,
    this.uri,
    this.secret,
    this.error,
  });

  final bool enroll;
  final bool busy;
  final String? uri;
  final String? secret;
  final String? error;
  final Future<void> Function(String) onVerify;
  final Future<void> Function() onLogout;

  @override
  State<_TotpScreen> createState() => _TotpScreenState();
}

class _TotpScreenState extends State<_TotpScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('MyMoney Admin · Two-factor security'),
      actions: [TextButton(onPressed: widget.onLogout, child: const Text('Sign out'))],
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  Icon(widget.enroll ? Icons.phonelink_lock_rounded : Icons.verified_user_rounded, color: _emerald, size: 42),
                  const SizedBox(height: 12),
                  Text(widget.enroll ? 'Set up your authenticator' : 'Verify your identity', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(widget.enroll ? 'Scan this QR code with an authenticator app, then enter its six-digit code.' : 'Enter the current six-digit code from your authenticator app.', textAlign: TextAlign.center),
                  if (widget.enroll && widget.uri != null) ...[
                    const SizedBox(height: 20),
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: QrImageView(data: widget.uri!, size: 190)),
                    if (widget.secret != null) ...[
                      const SizedBox(height: 10),
                      const Text('Manual setup key'),
                      SelectableText(widget.secret!, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600)),
                    ],
                  ],
                  const SizedBox(height: 22),
                  TextField(controller: _code, autofocus: true, keyboardType: TextInputType.number, maxLength: 6, textAlign: TextAlign.center, style: const TextStyle(letterSpacing: 8, fontSize: 24), decoration: const InputDecoration(labelText: '6-digit code', counterText: '')),
                  if (widget.error != null) ...[
                    const SizedBox(height: 10),
                    Text(widget.error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(width: double.infinity, child: FilledButton(onPressed: widget.busy ? null : () => widget.onVerify(_code.text.trim()), style: FilledButton.styleFrom(backgroundColor: _emerald, padding: const EdgeInsets.symmetric(vertical: 15)), child: widget.busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(widget.enroll ? 'Verify and enable 2FA' : 'Verify and continue'))),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _UnauthorizedScreen extends StatelessWidget {
  const _UnauthorizedScreen({required this.onBack});

  final Future<void> Function() onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.gpp_bad_outlined, size: 54, color: _emerald),
          const SizedBox(height: 14),
          Text('Unauthorized', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text('This account is not an active MyMoney administrator.'),
          const SizedBox(height: 18),
          OutlinedButton(onPressed: onBack, child: const Text('Return to sign in')),
        ]),
      ),
    ),
  );
}

class _NavItem {
  const _NavItem(this.keyName, this.label, this.icon);

  final String keyName;
  final String label;
  final IconData icon;
}

class _DashboardShell extends StatefulWidget {
  const _DashboardShell({
    required this.api,
    required this.summary,
    required this.email,
    required this.onLogout,
  });

  final AdminApi api;
  final Map<String, dynamic> summary;
  final String email;
  final Future<void> Function() onLogout;

  @override
  State<_DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<_DashboardShell> {
  String _page = 'overview';
  Timer? _idleTimer;
  late final List<String> _permissions = List<String>.from(widget.summary['permissions'] ?? const []);
  bool get _superAdmin => widget.summary['is_super_admin'] == true;

  List<_NavItem> get _items => [
    const _NavItem('overview', 'Overview', Icons.dashboard_outlined),
    if (_permissions.contains('feedback')) const _NavItem('feedback', 'Feedbacks', Icons.forum_outlined),
    if (_permissions.contains('users')) const _NavItem('users', 'Users', Icons.people_outline_rounded),
    if (_permissions.contains('features') || _permissions.contains('website')) const _NavItem('config', 'Features & Website', Icons.tune_rounded),
    if (_permissions.contains('database')) const _NavItem('database', 'Database Manager', Icons.storage_outlined),
    if (_superAdmin) const _NavItem('admins', 'Admin & Permissions', Icons.admin_panel_settings_outlined),
    if (_superAdmin) const _NavItem('monitoring', 'Backend Monitoring', Icons.monitor_heart_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _resetIdleTimer();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(minutes: 30), widget.onLogout);
  }

  Widget _pageContent() => switch (_page) {
    'feedback' => _FeedbackPanel(api: widget.api),
    'users' => _UsersPanel(api: widget.api),
    'config' => _ConfigPanel(api: widget.api, permissions: _permissions),
    'database' => _DatabasePanel(api: widget.api),
    'admins' => _AdminsPanel(api: widget.api),
    'monitoring' => _MonitoringPanel(api: widget.api),
    _ => _OverviewPanel(api: widget.api, initialSummary: widget.summary),
  };

  void _select(String key) {
    setState(() => _page = key);
    Navigator.of(context).maybePop();
  }

  Widget _navigation({required bool compact}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!compact) ...[
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 16, 20),
          child: Row(children: [Icon(Icons.account_balance_wallet_rounded, color: _emerald), SizedBox(width: 10), Expanded(child: Text('MyMoney Admin', style: TextStyle(fontWeight: FontWeight.w700, color: _emerald, fontSize: 16)))]),
        ),
        const Divider(height: 1),
      ],
      for (final item in _items)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          child: ListTile(
            selected: _page == item.keyName,
            selectedColor: _emerald,
            selectedTileColor: const Color(0xffeaf3ee),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: Icon(item.icon),
            title: Text(item.label, style: const TextStyle(fontSize: 14)),
            onTap: () => _select(item.keyName),
          ),
        ),
      const Spacer(),
      if (_superAdmin)
        const Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 12), child: Row(children: [Icon(Icons.verified_user_outlined, color: _emerald, size: 18), SizedBox(width: 8), Expanded(child: Text('Super Admin · locked', style: TextStyle(color: _emerald, fontSize: 12, fontWeight: FontWeight.w600)))])),
    ],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 850;
      return Listener(
        onPointerDown: (_) => _resetIdleTimer(),
        child: Focus(
          onKeyEvent: (context, event) {
            _resetIdleTimer();
            return KeyEventResult.ignored;
          },
          child: Scaffold(
            backgroundColor: _surface,
            appBar: desktop
                ? null
                : AppBar(
                    title: const Text('MyMoney Admin'),
                    actions: [IconButton(tooltip: 'Sign out', onPressed: widget.onLogout, icon: const Icon(Icons.logout_rounded))],
                  ),
            drawer: desktop ? null : Drawer(child: SafeArea(child: _navigation(compact: true))),
            body: Row(
              children: [
                if (desktop)
                  SizedBox(width: 250, child: DecoratedBox(decoration: const BoxDecoration(color: Colors.white, border: Border(right: BorderSide(color: Color(0xffe6eee9)))), child: _navigation(compact: false))),
                Expanded(
                  child: Column(
                    children: [
                      if (desktop)
                        Container(
                          height: 72,
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Color(0xffe6eee9)))),
                          child: Row(children: [Expanded(child: Text(_items.firstWhere((item) => item.keyName == _page, orElse: () => _items.first).label, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))), const Icon(Icons.account_circle_outlined, color: _emerald), const SizedBox(width: 8), Flexible(child: Text(widget.email, overflow: TextOverflow.ellipsis)), const SizedBox(width: 16), TextButton.icon(onPressed: widget.onLogout, icon: const Icon(Icons.logout_rounded), label: const Text('Sign out'))]),
                        ),
                      Expanded(child: _pageContent()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _OverviewPanel extends StatefulWidget {
  const _OverviewPanel({required this.api, required this.initialSummary});

  final AdminApi api;
  final Map<String, dynamic> initialSummary;

  @override
  State<_OverviewPanel> createState() => _OverviewPanelState();
}

class _OverviewPanelState extends State<_OverviewPanel> {
  late Map<String, dynamic> _data = widget.initialSummary;
  String? _error;

  Future<void> _reload() async {
    try {
      final response = Map<String, dynamic>.from(await widget.api.call('get_dashboard_summary') as Map);
      if (mounted) setState(() { _data = response; _error = null; });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = <(String, String, IconData)>[];
    if (_data.containsKey('feedback_total')) cards.add(('Feedback', '${_data['feedback_total']}', Icons.forum_outlined));
    if (_data.containsKey('feedback_new')) cards.add(('New feedback', '${_data['feedback_new']}', Icons.mark_email_unread_outlined));
    if (_data.containsKey('users_total')) cards.add(('Users', '${_data['users_total']}', Icons.people_outline_rounded));
    if (_data.containsKey('users_suspended')) cards.add(('Suspended users', '${_data['users_suspended']}', Icons.person_off_outlined));
    final configs = (_data['app_config'] as List? ?? const []).whereType<Map>().toList();
    return _PanelScaffold(
      title: 'Overview',
      subtitle: 'A permission-scoped snapshot of MyMoney operations.',
      actions: [IconButton(onPressed: _reload, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded))],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_error != null) _ErrorMessage(_error!),
        Wrap(spacing: 14, runSpacing: 14, children: [for (final item in cards) _MetricCard(label: item.$1, value: item.$2, icon: item.$3)]),
        if (configs.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Live controls', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final entry in configs) Card(child: ListTile(leading: const Icon(Icons.tune_rounded, color: _emerald), title: Text('${entry['key']}'), subtitle: Text('${entry['value']}'))),
        ],
        if (cards.isEmpty && configs.isEmpty) const _EmptyMessage('Your administrator account is active. Available dashboard metrics depend on your permissions.'),
      ]),
    );
  }
}

class _FeedbackPanel extends StatefulWidget {
  const _FeedbackPanel({required this.api});

  final AdminApi api;

  @override
  State<_FeedbackPanel> createState() => _FeedbackPanelState();
}

class _FeedbackPanelState extends State<_FeedbackPanel> {
  final _search = TextEditingController();
  String _status = 'all';
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); unawaited(_load()); }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.api.call('list_feedback', params: {'search': _search.text.trim(), 'status': _status});
      if (mounted) setState(() { _rows = (result as List).map((row) => Map<String, dynamic>.from(row as Map)).toList(); _loading = false; });
    } catch (error) { if (mounted) setState(() { _error = error.toString(); _loading = false; }); }
  }

  Future<void> _setStatus(Map<String, dynamic> row, String status) async {
    try { await widget.api.call('update_feedback_status', params: {'id': row['id'], 'status': status}); await _load(); }
    catch (error) { if (mounted) _showSnack(context, error.toString()); }
  }

  Future<void> _inspect(Map<String, dynamic> row) async {
    await showDialog<void>(context: context, builder: (context) => AlertDialog(
      title: Text(row['title']?.toString() ?? 'Feedback'),
      content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('${row['feedback_type'] ?? 'Feedback'} · ${row['created_at'] ?? ''}'),
        if (row['rating'] != null) Text('Rating: ${row['rating']}/5'),
        const SizedBox(height: 16),
        SelectableText(row['message']?.toString() ?? ''),
        if (row['contact_email'] != null) ...[const SizedBox(height: 12), Text('Contact: ${row['contact_email']}')],
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ));
  }

  @override
  Widget build(BuildContext context) => _PanelScaffold(
    title: 'Feedbacks',
    subtitle: 'Review submissions, inspect descriptions, and track resolution.',
    actions: [IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded))],
    child: Column(children: [
      Row(children: [
        Expanded(child: TextField(controller: _search, onSubmitted: (_) => _load(), decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), labelText: 'Search feedback'))),
        const SizedBox(width: 10),
        SizedBox(width: 150, child: DropdownButtonFormField<String>(initialValue: _status, decoration: const InputDecoration(labelText: 'Status'), items: const [DropdownMenuItem(value: 'all', child: Text('All')), DropdownMenuItem(value: 'new', child: Text('New')), DropdownMenuItem(value: 'reviewed', child: Text('Reviewed')), DropdownMenuItem(value: 'resolved', child: Text('Resolved'))], onChanged: (value) { if (value != null) setState(() => _status = value); unawaited(_load()); })),
        IconButton(onPressed: _load, icon: const Icon(Icons.search)),
      ]),
      const SizedBox(height: 16),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _ErrorMessage(_error!),
      if (!_loading && _rows.isEmpty) const _EmptyMessage('No feedback matches this filter.'),
      for (final row in _rows) Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(row['title']?.toString() ?? 'Feedback', style: const TextStyle(fontWeight: FontWeight.w700))), _StatusPill('${row['status'] ?? 'new'}')]),
        const SizedBox(height: 4),
        Text('${row['feedback_type'] ?? 'Feedback'} · ${row['created_at'] ?? ''}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
        const SizedBox(height: 10),
        Text(row['message']?.toString() ?? '', maxLines: 3, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [TextButton.icon(onPressed: () => _inspect(row), icon: const Icon(Icons.open_in_new, size: 17), label: const Text('Inspect')), for (final status in const ['reviewed', 'resolved']) if (row['status'] != status) TextButton(onPressed: () => _setStatus(row, status), child: Text('Mark $status'))]),
      ]))),
    ]),
  );
}

class _UsersPanel extends StatefulWidget {
  const _UsersPanel({required this.api});

  final AdminApi api;

  @override
  State<_UsersPanel> createState() => _UsersPanelState();
}

class _UsersPanelState extends State<_UsersPanel> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); unawaited(_load()); }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await widget.api.call('list_users', params: {'search': _search.text.trim()});
      if (mounted) setState(() { _rows = (rows as List).map((row) => Map<String, dynamic>.from(row as Map)).toList(); _loading = false; });
    } catch (error) { if (mounted) setState(() { _error = error.toString(); _loading = false; }); }
  }

  Future<void> _toggle(Map<String, dynamic> row, bool active) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(active ? 'Re-enable account?' : 'Suspend account?'),
      content: Text(active ? 'This user will be able to sign in again.' : 'This user will no longer be able to sign in.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm'))],
    ));
    if (confirmed != true) return;
    try { await widget.api.call('set_user_active_status', params: {'id': row['id'], 'active': active}); await _load(); }
    catch (error) { if (mounted) _showSnack(context, error.toString()); }
  }

  @override
  Widget build(BuildContext context) => _PanelScaffold(
    title: 'Users',
    subtitle: 'Search Supabase accounts and manage active or suspended status.',
    actions: [IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded))],
    child: Column(children: [
      TextField(controller: _search, onSubmitted: (_) => _load(), decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), labelText: 'Search email or user ID', suffixIcon: IconButton(onPressed: _load, icon: const Icon(Icons.search)))),
      const SizedBox(height: 16),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _ErrorMessage(_error!),
      if (!_loading && _rows.isEmpty) const _EmptyMessage('No users found.'),
      for (final row in _rows) Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
        leading: CircleAvatar(backgroundColor: const Color(0xffeaf3ee), child: Icon(row['is_active'] == true ? Icons.person_outline : Icons.person_off_outlined, color: _emerald)),
        title: Text(row['email']?.toString() ?? 'No email', overflow: TextOverflow.ellipsis),
        subtitle: Text('Joined ${row['created_at'] ?? 'unknown'}\nID ${row['id'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis),
        isThreeLine: true,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text(row['is_active'] == true ? 'Active' : 'Suspended'), Switch(value: row['is_active'] == true, activeThumbColor: _emerald, onChanged: (value) => _toggle(row, value))]),
      )),
    ]),
  );
}

class _ConfigPanel extends StatefulWidget {
  const _ConfigPanel({required this.api, required this.permissions});

  final AdminApi api;
  final List<String> permissions;

  @override
  State<_ConfigPanel> createState() => _ConfigPanelState();
}

class _ConfigPanelState extends State<_ConfigPanel> {
  Map<String, dynamic> _values = {};
  final _message = TextEditingController();
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); unawaited(_load()); }

  @override
  void dispose() { _message.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final rows = await widget.api.call('get_app_config') as List;
      final values = <String, dynamic>{for (final row in rows) (row as Map)['key'].toString(): row['value']};
      if (mounted) setState(() { _values = values; _message.text = values['maintenance_message']?.toString() ?? ''; _loading = false; });
    } catch (error) { if (mounted) setState(() { _error = error.toString(); _loading = false; }); }
  }

  Future<void> _save(String key, dynamic value) async {
    try {
      await widget.api.call('update_app_config', params: {'key': key, 'value': value});
      if (mounted) setState(() => _values[key] = value);
      if (mounted) _showSnack(context, 'Saved ${key.replaceAll('_', ' ')}');
    } catch (error) { if (mounted) _showSnack(context, error.toString()); }
  }

  Widget _toggle(String key, String title, String subtitle) => SwitchListTile.adaptive(
    value: _values[key] == true,
    activeThumbColor: _emerald,
    title: Text(title),
    subtitle: Text(subtitle),
    onChanged: (value) => _save(key, value),
  );

  @override
  Widget build(BuildContext context) => _PanelScaffold(
    title: 'Features & Website',
    subtitle: 'Changes are applied through the secure admin API and cached by public clients.',
    actions: [IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded))],
    child: _loading ? const LinearProgressIndicator() : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_error != null) _ErrorMessage(_error!),
      if (widget.permissions.contains('website')) Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Public website', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        _toggle('public_site_live', 'Public Website Live', 'Turn off to show the branded maintenance page.'),
        TextField(controller: _message, maxLines: 3, maxLength: 500, decoration: const InputDecoration(labelText: 'Maintenance banner message')),
        Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: () => _save('maintenance_message', _message.text.trim()), child: const Text('Save message'))),
      ]))),
      if (widget.permissions.contains('features')) Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Public app features', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        _toggle('finance_news_enabled', 'Finance News', 'Enable or hide finance news in the public app.'),
        _toggle('market_watch_enabled', 'Market Watch', 'Enable or hide live market data and charts.'),
      ]))),
    ]),
  );
}

class _DatabasePanel extends StatefulWidget {
  const _DatabasePanel({required this.api});

  final AdminApi api;

  @override
  State<_DatabasePanel> createState() => _DatabasePanelState();
}

class _DatabasePanelState extends State<_DatabasePanel> {
  static const _tables = ['app_feedback', 'user_profiles'];
  String _table = _tables.first;
  List<Map<String, dynamic>> _rows = [];
  bool _loading = false;
  String? _error;

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = Map<String, dynamic>.from(await widget.api.call('query_table_safe', params: {'table': _table, 'limit': 50}) as Map);
      if (mounted) setState(() { _rows = (result['rows'] as List).map((row) => Map<String, dynamic>.from(row as Map)).toList(); _loading = false; });
    } catch (error) { if (mounted) setState(() { _error = error.toString(); _loading = false; }); }
  }

  Future<void> _editStatus(Map<String, dynamic> row) async {
    var status = row['status']?.toString() ?? 'new';
    final confirmed = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      title: const Text('Edit feedback status'),
      content: DropdownButtonFormField<String>(initialValue: status, items: const [DropdownMenuItem(value: 'new', child: Text('New')), DropdownMenuItem(value: 'reviewed', child: Text('Reviewed')), DropdownMenuItem(value: 'resolved', child: Text('Resolved'))], onChanged: (value) { if (value != null) setDialogState(() => status = value); }),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm save'))],
    )));
    if (confirmed != true) return;
    try {
      await widget.api.call('update_row_safe', params: {'table': _table, 'id': row['id'], 'values': {'status': status}});
      await _load();
    } catch (error) { if (mounted) _showSnack(context, error.toString()); }
  }

  @override
  Widget build(BuildContext context) => _PanelScaffold(
    title: 'Database Manager',
    subtitle: 'Read-only by default; only the feedback status field is editable.',
    actions: [IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded))],
    child: Column(children: [
      Row(children: [Expanded(child: DropdownButtonFormField<String>(initialValue: _table, decoration: const InputDecoration(labelText: 'Allow-listed table'), items: [for (final table in _tables) DropdownMenuItem(value: table, child: Text(table))], onChanged: (value) { if (value != null) setState(() => _table = value); })), const SizedBox(width: 10), FilledButton.icon(onPressed: _load, icon: const Icon(Icons.table_view_rounded), label: const Text('Load'))]),
      const SizedBox(height: 12),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _ErrorMessage(_error!),
      if (!_loading && _rows.isEmpty) const _EmptyMessage('Select a table and load its rows.'),
      for (final row in _rows) Card(margin: const EdgeInsets.only(bottom: 8), child: ExpansionTile(
        title: Text('${row['title'] ?? row['name'] ?? row['user_id'] ?? row['id'] ?? 'Row'}', maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('ID ${row['id'] ?? row['user_id'] ?? ''}'),
        trailing: _table == 'app_feedback' ? TextButton(onPressed: () => _editStatus(row), child: Text('Edit ${row['status'] ?? 'new'}')) : null,
        children: [Padding(padding: const EdgeInsets.all(12), child: SelectableText(const JsonEncoder.withIndent('  ').convert(row), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)))],
      )),
    ]),
  );
}

class _AdminsPanel extends StatefulWidget {
  const _AdminsPanel({required this.api});

  final AdminApi api;

  @override
  State<_AdminsPanel> createState() => _AdminsPanelState();
}

class _AdminsPanelState extends State<_AdminsPanel> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final Set<String> _selected = {};
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); unawaited(_load()); }

  @override
  void dispose() { _email.dispose(); _name.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { final result = await widget.api.call('list_admins') as List; if (mounted) setState(() { _rows = result.map((row) => Map<String, dynamic>.from(row as Map)).toList(); _loading = false; }); }
    catch (error) { if (mounted) { setState(() => _loading = false); _showSnack(context, error.toString()); } }
  }

  Future<void> _save(Map<String, dynamic> row, {List<String>? permissions, bool? active}) async {
    try {
      await widget.api.call('upsert_admin', params: {
        'user_id': row['user_id'], 'email': row['email'], 'display_name': row['display_name'],
        'permissions': permissions ?? List<String>.from(row['permissions'] ?? const []),
        'is_active': active ?? row['is_active'],
      });
      await _load();
    } catch (error) { if (mounted) _showSnack(context, error.toString()); }
  }

  Future<void> _invite() async {
    try {
      await widget.api.call('upsert_admin', params: {'email': _email.text.trim(), 'display_name': _name.text.trim(), 'permissions': _selected.toList(), 'is_active': true});
      _email.clear(); _name.clear(); _selected.clear();
      await _load();
      if (mounted) _showSnack(context, 'Invitation sent.');
    } catch (error) { if (mounted) _showSnack(context, error.toString()); }
  }

  Future<void> _remove(Map<String, dynamic> row) async {
    final accepted = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Remove administrator?'),
      content: Text('Remove admin access for ${row['email']}?'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove'))],
    ));
    if (accepted != true) return;
    try { await widget.api.call('remove_admin', params: {'user_id': row['user_id']}); await _load(); }
    catch (error) { if (mounted) _showSnack(context, error.toString()); }
  }

  @override
  Widget build(BuildContext context) => _PanelScaffold(
    title: 'Admin & Permissions',
    subtitle: 'Invite sub-admins and manage granular permissions. The Super Admin cannot be changed here.',
    actions: [IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded))],
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Invite administrator', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address')),
        const SizedBox(height: 10),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Display name (optional)')),
        Wrap(spacing: 8, children: [for (final permission in _permissions) FilterChip(label: Text(permission), selected: _selected.contains(permission), onSelected: (checked) => setState(() { checked ? _selected.add(permission) : _selected.remove(permission); }))]),
        Align(alignment: Alignment.centerRight, child: FilledButton.icon(onPressed: _invite, icon: const Icon(Icons.mail_outline), label: const Text('Invite'))),
      ]))),
      const SizedBox(height: 12),
      if (_loading) const LinearProgressIndicator(),
      for (final row in _rows) Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(row['display_name']?.toString().isNotEmpty == true ? row['display_name'].toString() : row['email'].toString(), style: const TextStyle(fontWeight: FontWeight.w700))), if (row['is_super_admin'] == true) const _StatusPill('SUPER ADMIN · LOCKED') else Row(mainAxisSize: MainAxisSize.min, children: [const Text('Active'), Switch(value: row['is_active'] == true, activeThumbColor: _emerald, onChanged: (value) => _save(row, active: value)), IconButton(onPressed: () => _remove(row), tooltip: 'Remove admin', icon: const Icon(Icons.delete_outline_rounded))])]),
        if (row['is_super_admin'] == true) const Text('This protected account is managed only through a direct database migration.'),
        Wrap(spacing: 4, children: [for (final permission in _permissions) FilterChip(label: Text(permission), selected: List<String>.from(row['permissions'] ?? const []).contains(permission), onSelected: row['is_super_admin'] == true ? null : (checked) { final selected = List<String>.from(row['permissions'] ?? const []); checked ? selected.add(permission) : selected.remove(permission); _save(row, permissions: selected); })]),
      ]))),
    ]),
  );
}

class _MonitoringPanel extends StatefulWidget {
  const _MonitoringPanel({required this.api});

  final AdminApi api;

  @override
  State<_MonitoringPanel> createState() => _MonitoringPanelState();
}

class _MonitoringPanelState extends State<_MonitoringPanel> {
  final _search = TextEditingController();
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() { super.initState(); unawaited(_load()); }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try { final result = Map<String, dynamic>.from(await widget.api.call('get_monitoring_overview') as Map); if (mounted) setState(() { _data = result; _loading = false; }); }
    catch (error) { if (mounted) setState(() { _error = error.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final services = (_data?['services'] as List? ?? const []).whereType<Map>().toList();
    final logs = (_data?['recent_health'] as List? ?? const []).whereType<Map>().toList();
    final audit = (_data?['recent_audit'] as List? ?? const []).whereType<Map>().where((row) => jsonEncode(row).toLowerCase().contains(_search.text.toLowerCase())).toList();
    return _PanelScaffold(
      title: 'Backend Monitoring',
      subtitle: 'Edge Function health, recent errors, account totals, and immutable admin audit history.',
      actions: [IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded))],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) _ErrorMessage(_error!),
        if (_data != null) Wrap(spacing: 12, runSpacing: 12, children: [
          _MetricCard(label: 'Users', value: '${_data!['users_total']}', icon: Icons.people_outline),
          _MetricCard(label: 'Active users', value: '${_data!['users_active']}', icon: Icons.person_outline_rounded),
          _MetricCard(label: 'Suspended', value: '${_data!['users_suspended']}', icon: Icons.person_off_outlined),
          _MetricCard(label: 'Feedback', value: '${_data!['feedback_total']}', icon: Icons.forum_outlined),
          _MetricCard(label: 'New feedback', value: '${_data!['feedback_new']}', icon: Icons.mark_email_unread_outlined),
          _MetricCard(label: 'Errors · 24h', value: '${_data!['error_count_24h']}', icon: Icons.error_outline),
        ]),
        const SizedBox(height: 20),
        Text('Edge Function health', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        Wrap(spacing: 10, runSpacing: 10, children: [for (final row in services) SizedBox(width: 250, child: Card(child: ListTile(leading: Icon(row['status'] == 'ok' ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: row['status'] == 'ok' ? _emerald : Colors.deepOrange), title: Text('${row['service_name']}'), subtitle: Text('${row['status']} · ${row['latency_ms'] ?? '—'} ms\n${row['message'] ?? ''}'))))]),
        if (services.isEmpty && !_loading) const _EmptyMessage('Health is reported after the Edge Functions are deployed and receive traffic.'),
        const SizedBox(height: 18),
        Text('Recent health events', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        for (final row in logs.take(30)) ListTile(dense: true, leading: Icon(Icons.circle, size: 10, color: row['status'] == 'error' ? Colors.red : _emerald), title: Text('${row['service_name']} · ${row['status']}'), subtitle: Text('${row['created_at']} · ${row['latency_ms'] ?? '—'} ms · ${row['message'] ?? ''}')),
        const SizedBox(height: 18),
        Text('Admin audit trail', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _search, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search audit events')),
        for (final row in audit.take(100)) Card(margin: const EdgeInsets.only(top: 8), child: ListTile(title: Text('${row['action']} · ${row['target_type'] ?? ''}'), subtitle: Text('${row['actor_email'] ?? 'Unknown actor'} · ${row['created_at']}\n${row['target_id'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis))),
      ]),
    );
  }
}

class _PanelScaffold extends StatelessWidget {
  const _PanelScaffold({required this.title, required this.subtitle, required this.child, this.actions = const []});

  final String title;
  final String subtitle;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(children: [
    if (MediaQuery.sizeOf(context).width < 850) Padding(padding: const EdgeInsets.fromLTRB(20, 14, 14, 0), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)), Text(subtitle, style: Theme.of(context).textTheme.bodySmall)])), ...actions])),
    Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1120), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (MediaQuery.sizeOf(context).width >= 850) Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: Colors.black54))])), ...actions]),
      const SizedBox(height: 20),
      child,
    ]))))),
  ]);
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(width: 220, child: Card(child: Padding(padding: const EdgeInsets.all(18), child: Row(children: [Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xffeaf3ee), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _emerald)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)), Text(label, style: const TextStyle(color: Colors.black54))]))]))));
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: const Color(0xffeaf3ee), borderRadius: BorderRadius.circular(20)), child: Text(label.toUpperCase(), style: const TextStyle(color: _emerald, fontSize: 10, fontWeight: FontWeight.w700)));
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 28), child: Center(child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54))));
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(message, style: const TextStyle(color: Colors.red)));
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}