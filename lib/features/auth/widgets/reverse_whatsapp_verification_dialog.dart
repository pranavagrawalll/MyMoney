import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/reverse_whatsapp_otp_service.dart';
import 'package:mymoney/features/auth/widgets/auth_motion_header.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

Future<bool> showReverseWhatsAppVerificationDialog({
  required BuildContext context,
  required AuthService authService,
  required String phoneE164,
}) async {
  final config = await CloudSyncConfig.load();
  if (!config.hasSupabase || !config.hasWhatsAppReverseOtp) {
    if (context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(
          backgroundColor: Color(0xFFFFFEFC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          title: Text('WhatsApp verification unavailable'),
          content: Text(
            'WhatsApp verification is not configured in this build',
          ),
        ),
      );
    }
    return false;
  }
  final session = await authService.activeCloudSession();
  if (session == null) {
    if (context.mounted) await _showSignInRequired(context);
    return false;
  }
  final service = ReverseWhatsAppOtpService();
  late final ReverseWhatsAppChallenge challenge;
  try {
    challenge = await service.create(
      phoneE164: phoneE164,
      session: session,
      config: config,
      refreshSession: authService.refreshActiveCloudSession,
    );
  } on ReverseWhatsAppSessionException {
    service.dispose();
    if (context.mounted) await _showSignInRequired(context);
    return false;
  } catch (e, stackTrace) {
    developer.log(
      'Could not start Reverse WhatsApp OTP verification.',
      name: 'ReverseWhatsAppVerificationDialog',
      error: e,
      stackTrace: stackTrace,
    );
    service.dispose();
    if (context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(
          backgroundColor: Color(0xFFFFFEFC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          title: Text('Could not start verification'),
          content: Text(
            'Check your connection and account settings, then try again.',
          ),
        ),
      );
    }
    return false;
  }
  if (!context.mounted) {
    service.dispose();
    return false;
  }
  final verificationSession = await authService.activeCloudSession() ?? session;
  if (!context.mounted) {
    service.dispose();
    return false;
  }
  try {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _ReverseWhatsAppDialog(
            service: service,
            session: verificationSession,
            config: config,
            challenge: challenge,
          ),
        ) ??
        false;
  } finally {
    service.dispose();
  }
}

Future<void> _showSignInRequired(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (_) => const AlertDialog(
      backgroundColor: Color(0xFFFFFEFC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      title: Text('Sign in required'),
      content: Text('Sign in to verify your phone number on WhatsApp.'),
    ),
  );
}

class _ReverseWhatsAppDialog extends StatefulWidget {
  const _ReverseWhatsAppDialog({
    required this.service,
    required this.session,
    required this.config,
    required this.challenge,
  });

  final ReverseWhatsAppOtpService service;
  final CloudAuthSession session;
  final CloudSyncConfig config;
  final ReverseWhatsAppChallenge challenge;

  @override
  State<_ReverseWhatsAppDialog> createState() => _ReverseWhatsAppDialogState();
}

class _ReverseWhatsAppDialogState extends State<_ReverseWhatsAppDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _successController;
  SupabaseClient? _realtimeClient;
  RealtimeChannel? _channel;
  bool _checking = false;
  bool _verified = false;
  bool _disableAnimations = false;
  int _remainingSeconds = 0;
  Timer? _countdownTimer;
  String? _message;

  @override
  void initState() {
    super.initState();
    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _remainingSeconds = _secondsRemaining();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remainingSeconds = _secondsRemaining());
      if (_remainingSeconds == 0) _countdownTimer?.cancel();
    });
    unawaited(_subscribeToVerification());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_showWhatsApp());
    });
  }

  int _secondsRemaining() {
    final seconds = widget.challenge.expiresAt
        .difference(DateTime.now())
        .inSeconds;
    return seconds > 0 ? seconds : 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.of(context).disableAnimations;
    if (_disableAnimations) _successController.value = 1;
  }

  Future<void> _subscribeToVerification() async {
    try {
      final client = SupabaseClient(
        widget.config.normalizedSupabaseUrl,
        widget.config.supabaseAnonKey,
      );
      _realtimeClient = client;
      await client.realtime.setAuth(widget.session.accessToken);
      if (!mounted) return;
      final channel = client.channel(
        'phone-verification-${widget.challenge.id}',
      );
      _channel = channel;
      channel
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'phone_verifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id',
              value: widget.challenge.id,
            ),
            callback: (payload) {
              if (!mounted || payload.newRecord['verified'] != true) return;
              unawaited(_completeVerification());
            },
          )
          .subscribe();
    } catch (_) {
      // The manual status check remains available if Realtime is unavailable.
    }
  }

  Future<void> _completeVerification() async {
    if (!mounted || _verified) return;
    _countdownTimer?.cancel();
    setState(() {
      _verified = true;
      _message = null;
    });
    if (_disableAnimations) {
      _successController.value = 1;
    } else {
      await _successController.forward(from: 0);
    }
  }

  Future<void> _showWhatsApp() async {
    if (!mounted) return;
    if (_remainingSeconds == 0) {
      setState(
        () => _message = 'This code has expired. Start a new verification.',
      );
      return;
    }
    try {
      final uri = widget.service.messageUri(
        businessNumber: widget.config.whatsAppBusinessNumber,
        code: widget.challenge.code,
      );
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        setState(() => _message = 'Could not open WhatsApp on this device.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Could not open WhatsApp on this device.');
      }
    }
  }

  Future<void> _checkStatus() async {
    if (!mounted || _checking || _remainingSeconds == 0) return;
    setState(() => _checking = true);
    try {
      final verified = await widget.service.isVerified(
        challengeId: widget.challenge.id,
        session: widget.session,
        config: widget.config,
      );
      if (!mounted) return;
      if (verified) {
        await _completeVerification();
      } else {
        setState(
          () => _message = 'Not verified yet. Send the pre-filled WhatsApp message, then try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Could not check the status. Try again.');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    final channel = _channel;
    final client = _realtimeClient;
    if (channel != null && client != null) {
      unawaited(client.removeChannel(channel));
    }
    _successController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AlertDialog(
      backgroundColor: isDark
          ? const Color(0xFF13201B)
          : const Color(0xFFFFFEFC),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AuthMotionHeader(
            eyebrow: 'ACCOUNT VERIFICATION',
            title: _verified ? 'Phone verified' : 'Verify on WhatsApp',
            subtitle: _verified
                ? 'Your account recovery option is ready.'
                : 'Confirm your number privately through WhatsApp.',
            height: 112,
          ),
          const SizedBox(height: 12),
          if (_verified)
            RepaintBoundary(
              child: SizedBox(
                height: 100,
                width: 180,
                child: AnimatedBuilder(
                  animation: _successController,
                  builder: (context, child) => CustomPaint(
                    painter: _VerificationConfettiPainter(
                      progress: _successController.value,
                    ),
                    child: Transform.scale(
                      scale: 0.88 + 0.12 * _successController.value,
                      child: child,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF16A34A),
                      size: 62,
                    ),
                  ),
                ),
              ),
            ),
          if (!_verified) ...[
            const Text(
              'Send the pre-filled message in WhatsApp to verify your number.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            SelectableText(
              widget.challenge.code,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.4),
            ),
            const SizedBox(height: 8),
            Text('Time remaining: $minutes:$seconds'),
          ] else ...[
            const Text(
              'Verified',
              style: TextStyle(
                color: Color(0xFF16A34A),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Text('Your number has been verified successfully.'),
          ],
          if (_message != null) ...[
            const SizedBox(height: 10),
            Text(
              _message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFB91C1C)),
            ),
          ],
        ],
      ),
      actions: [
        if (!_verified)
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Later'),
          ),
        if (!_verified)
          TextButton(
            onPressed: _checking || _remainingSeconds == 0
                ? null
                : _checkStatus,
            child: Text(_checking ? 'Checking...' : 'Check Status'),
          ),
        if (!_verified)
          FilledButton(
            onPressed: _remainingSeconds == 0 ? null : _showWhatsApp,
            child: const Text('Verify on WhatsApp'),
          )
        else
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Done'),
          ),
      ],
    );
  }
}

class _VerificationConfettiPainter extends CustomPainter {
  const _VerificationConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    const colors = [
      Color(0xFF16A34A),
      Color(0xFFD4AF37),
      Color(0xFF34D399),
      Color(0xFFF59E0B),
    ];
    final paint = Paint()..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    final spread = 12 + progress * size.width * 0.48;
    final alpha = (1 - progress).clamp(0.0, 1.0);
    for (var index = 0; index < 24; index++) {
      final angle = (index * 2.399963) % (math.pi * 2);
      final radius = spread * (0.55 + (index % 5) * 0.11);
      paint.color = colors[index % colors.length].withValues(alpha: alpha);
      final position = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(angle + progress * 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 5, height: 9),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_VerificationConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
