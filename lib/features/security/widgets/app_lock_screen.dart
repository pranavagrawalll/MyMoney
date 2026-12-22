import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';

class AppLockScreen extends StatefulWidget {
  final AppLockService service;
  final VoidCallback onUsePasswordFallback;

  const AppLockScreen({
    super.key,
    required this.service,
    required this.onUsePasswordFallback,
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);
  bool _verifying = false;
  String? _error;

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    final ok = await widget.service.unlock();
    if (!mounted) return;
    setState(() {
      _verifying = false;
      if (!ok) _error = 'Authentication cancelled or failed. Try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF064635);
    return Scaffold(
      backgroundColor: const Color(0xFFF6FBF8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.94, end: 1.04).animate(
                      CurvedAnimation(
                        parent: _pulseController,
                        curve: Curves.easeInOut,
                      ),
                    ),
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [emerald, Color(0xFF0A6C52)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: emerald.withValues(alpha: 0.25),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.fingerprint_rounded,
                        size: 46,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'MyMoney is locked',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: emerald,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Verify with your fingerprint, Face ID, Touch ID, or device lock to continue.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.grey.shade700,
                      height: 1.4,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey('app_lock_unlock_btn'),
                      onPressed: _verifying ? null : _unlock,
                      style: FilledButton.styleFrom(
                        backgroundColor: emerald,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _verifying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.lock_open_rounded),
                      label: Text(
                        _verifying
                            ? 'Verifying…'
                            : 'Unlock with Biometrics / Passkey',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    key: const ValueKey('app_lock_password_fallback_btn'),
                    onPressed: widget.onUsePasswordFallback,
                    icon: const Icon(Icons.password_rounded, size: 18),
                    label: const Text('Sign in with Password'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
