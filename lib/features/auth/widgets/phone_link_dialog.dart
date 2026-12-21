import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/key_lock_otp_screen.dart';
import 'package:mymoney/features/auth/widgets/reverse_whatsapp_verification_dialog.dart';
import 'package:mymoney/widgets/app_animations.dart';

/// Prompts the user to optionally link a mobile number or defer via
/// "Remind me later".
Future<bool> showPhoneLinkingPrompt({
  required BuildContext context,
  required AuthService authService,
  OtpDeliveryGateway? otpGateway,
}) async {
  final account = authService.currentAccount;
  if (account == null) return false;

  final request = await showDialog<_PhoneLinkRequest>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PhoneLinkDialog(account: account),
  );
  if (request == null || !context.mounted) {
    return false;
  }

  // Save unverified number first so masked preview displays accurately.
  await authService.linkAndVerifyPhone(
    countryCode: request.countryCode,
    phoneNumber: request.phoneNumber,
    verified: false,
  );
  if (!context.mounted) return false;

  final updated = authService.currentAccount!;
  final verified = await showReverseWhatsAppVerificationDialog(
    context: context,
    authService: authService,
    phoneE164: updated.e164Phone,
  );
  if (verified) {
    await authService.markPhoneVerified();
  }
  return verified;
}

class _PhoneLinkRequest {
  const _PhoneLinkRequest(this.countryCode, this.phoneNumber);
  final String countryCode;
  final String phoneNumber;
}

class _PhoneLinkDialog extends StatefulWidget {
  const _PhoneLinkDialog({required this.account});
  final UserAccount account;

  @override
  State<_PhoneLinkDialog> createState() => _PhoneLinkDialogState();
}

class _PhoneLinkDialogState extends State<_PhoneLinkDialog> {
  static const _commonCodes = ['+91', '+1', '+44', '+61', '+65', '+971'];
  late final TextEditingController _countryController;
  late final TextEditingController _phoneController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _countryController = TextEditingController(
      text: _commonCodes.contains(widget.account.phoneCountryCode)
          ? widget.account.phoneCountryCode
          : '+91',
    );
    _phoneController = TextEditingController(
      text: widget.account.phoneNumber ?? '',
    );
  }

  @override
  void dispose() {
    _countryController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    final digits = _phoneController.text.trim();
    if (digits.length < 7 || digits.length > 15) {
      setState(() => _errorText = 'Enter a valid 7–15 digit number');
      return;
    }
    Navigator.of(context)
        .pop(_PhoneLinkRequest(_countryController.text.trim(), digits));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AlertDialog(
      backgroundColor: isDark
          ? const Color(0xFF13201B)
          : const Color(0xFFFFFEFC),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Link Your Phone Number'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Phone number is optional. Add one for account recovery and verify it on WhatsApp for @${widget.account.username}.',
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: DropdownButtonFormField<String>(
                    initialValue: _countryController.text,
                    decoration: const InputDecoration(labelText: 'Code'),
                    items: _commonCodes
                        .map(
                          (code) =>
                              DropdownMenuItem(value: code, child: Text(code)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) _countryController.text = value;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey('link_phone_number_field'),
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Phone Number (optional)',
                      hintText: '10-digit mobile number',
                      errorText: _errorText,
                      filled: true,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : const Color(0xFFF7F5F0),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('phone_remind_later_btn'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Remind me later'),
        ),
        FilledButton.icon(
          key: const ValueKey('phone_verify_now_btn'),
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF064635),
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.key_rounded, size: 17),
          label: const Text('Verify on WhatsApp'),
        ),
      ],
    );
  }
}

/// Pushes [KeyLockOtpScreen] cleanly for either phone or email verification.
Future<bool> launchPhoneOrEmailOtpScreen({
  required BuildContext context,
  required UserAccount account,
  required OtpChannelMode mode,
  OtpDeliveryGateway? gateway,
  void Function(OtpVerificationResult result)? onVerifiedResult,
}) async {
  final dest = mode == OtpChannelMode.verifyPhone
      ? account.e164Phone
      : account.email;
  final masked = mode == OtpChannelMode.verifyPhone
      ? account.maskedPhone
      : account.maskedEmail;

  final result = await Navigator.of(context).push<bool>(
    AnimatedScreenRoute<bool>(
      builder: (_) => KeyLockOtpScreen(
        mode: mode,
        destination: dest,
        maskedDestination: masked,
        gateway: gateway,
        onVerifiedResult: onVerifiedResult,
      ),
    ),
  );
  return result == true;
}

/// Offers safe non-destructive attachment of legacy un-scoped `mymoney.db` data
/// to the user's new personal account folder.
Future<void> showLegacyDataMigrationDialog({
  required BuildContext context,
  required AuthService authService,
}) async {
  final attach = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Row(
        children: [
          Icon(Icons.folder_copy_rounded, color: Color(0xFF047857)),
          SizedBox(width: 10),
          Expanded(child: Text('Attach Existing Local Data?')),
        ],
      ),
      content: const Text(
        'We found existing MyMoney records, balances, and preferences saved '
        'on this device from before multi-account isolation. Attach them safely '
        'into this account folder so nothing is lost?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogCtx).pop(false),
          child: const Text('Start Fresh'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF064E3B),
            foregroundColor: const Color(0xFFF6E6B4),
          ),
          onPressed: () => Navigator.of(dialogCtx).pop(true),
          child: const Text('Migrate My Data'),
        ),
      ],
    ),
  );

  if (attach == true) {
    await authService.attachLegacyDataToCurrentAccount();
  } else {
    await authService.dismissLegacyMigration();
  }
}
