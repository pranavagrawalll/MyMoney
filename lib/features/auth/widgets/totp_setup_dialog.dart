import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Enrolls a user-owned authenticator app through Supabase MFA.
Future<bool> showTotpSetupDialog({
  required BuildContext context,
  required AuthService authService,
}) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _TotpSetupDialog(authService: authService),
      ) ??
      false;
}

class _TotpSetupDialog extends StatefulWidget {
  const _TotpSetupDialog({required this.authService});

  final AuthService authService;

  @override
  State<_TotpSetupDialog> createState() => _TotpSetupDialogState();
}

class _TotpSetupDialogState extends State<_TotpSetupDialog> {
  final _code = TextEditingController();
  TotpEnrollment? _enrollment;
  String? _error;
  bool _loading = true;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _enroll();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _enroll() async {
    try {
      final enrollment = await widget.authService.enrollTotp();
      if (mounted) {
        setState(() => _enrollment = enrollment);
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on SupabaseAuthRequestException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not start authenticator setup.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    final enrollment = _enrollment;
    if (enrollment == null || _code.text.trim().length != 6) {
      setState(
        () => _error = 'Enter the 6-digit code from your authenticator.',
      );
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await widget.authService.verifyTotpEnrollment(
        factorId: enrollment.factorId,
        code: _code.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on SupabaseAuthRequestException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'That code could not be verified.');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Set up authenticator app'),
    content: SizedBox(
      width: 360,
      child: _loading
          ? const SizedBox(
              height: 160,
              child: Center(child: CircularProgressIndicator()),
            )
          : _enrollment == null
          ? Text(_error ?? 'Authenticator setup is unavailable.')
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Scan this QR code with Google Authenticator, Authy, or Apple Passwords.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFD1D5DB)),
                    ),
                    child: SizedBox(
                      width: 190,
                      height: 190,
                      child: QrImageView(
                        data: _enrollment!.uri,
                        version: QrVersions.auto,
                        size: 190,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                        gapless: false,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    _enrollment!.secret,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => Clipboard.setData(
                      ClipboardData(text: _enrollment!.secret),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy setup key'),
                  ),
                  TextField(
                    key: const ValueKey('totp_code_field'),
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: '6-digit authenticator code',
                      counterText: '',
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: Color(0xFFB91C1C)),
                    ),
                  ],
                ],
              ),
            ),
    ),
    actions: [
      TextButton(
        onPressed: _verifying ? null : () => Navigator.of(context).pop(false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const ValueKey('totp_verify_button'),
        onPressed: _loading || _enrollment == null || _verifying
            ? null
            : _verify,
        child: Text(_verifying ? 'Verifying...' : 'Verify & enable'),
      ),
    ],
  );
}
