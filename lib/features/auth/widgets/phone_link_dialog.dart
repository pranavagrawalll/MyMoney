import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/key_lock_otp_screen.dart';

/// Prompts the user to link their mobile number (defaulting to +91) and
/// optionally verify it via [KeyLockOtpScreen], or defer via "Remind me later".
Future<bool> showPhoneLinkingPrompt({
  required BuildContext context,
  required AuthService authService,
  OtpDeliveryGateway? otpGateway,
}) async {
  final account = authService.currentAccount;
  if (account == null) return false;

  final countryController = TextEditingController(
    text: account.phoneCountryCode ?? '+91',
  );
  final phoneController = TextEditingController(
    text: account.phoneNumber ?? '',
  );
  String? errorText;

  const commonCodes = ['+91', '+1', '+44', '+61', '+65', '+971'];

  final shouldVerifyNow = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final isDark = theme.brightness == Brightness.dark;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF064E3B).withValues(alpha: 0.14),
                  child: const Icon(
                    Icons.phonelink_lock_rounded,
                    color: Color(0xFF047857),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Link Your Phone Number',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add a mobile number to enable quick key-lock OTP verification and account recovery for @${account.username}.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 96,
                        child: DropdownButtonFormField<String>(
                          initialValue: commonCodes.contains(countryController.text)
                              ? countryController.text
                              : '+91',
                          decoration: InputDecoration(
                            labelText: 'Code',
                            filled: true,
                            fillColor: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFFF3F4F6),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                          ),
                          items: commonCodes
                              .map(
                                (code) => DropdownMenuItem(
                                  value: code,
                                  child: Text(code),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => countryController.text = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('link_phone_number_field'),
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: 'Mobile Number',
                            hintText: '0000000000',
                            errorText: errorText,
                            filled: true,
                            fillColor: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFFF3F4F6),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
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
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: const Text('Remind me later'),
              ),
              FilledButton.icon(
                key: const ValueKey('phone_verify_now_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF064E3B),
                  foregroundColor: const Color(0xFFF6E6B4),
                ),
                onPressed: () {
                  final digits = phoneController.text.trim();
                  if (digits.length < 7 || digits.length > 15) {
                    setModalState(() {
                      errorText = 'Enter a valid 7–15 digit number';
                    });
                    return;
                  }
                  Navigator.of(dialogCtx).pop(true);
                },
                icon: const Icon(Icons.key_rounded, size: 17),
                label: const Text('Verify Now'),
              ),
            ],
          );
        },
      );
    },
  );

  final cc = countryController.text.trim();
  final digits = phoneController.text.trim();
  countryController.dispose();
  phoneController.dispose();

  if (shouldVerifyNow != true || !context.mounted) {
    return false;
  }

  // Save unverified number first so masked preview displays accurately.
  await authService.linkAndVerifyPhone(
    countryCode: cc,
    phoneNumber: digits,
    verified: false,
  );
  if (!context.mounted) return false;

  final updated = authService.currentAccount!;
  final verified = await launchPhoneOrEmailOtpScreen(
    context: context,
    account: updated,
    mode: OtpChannelMode.verifyPhone,
    gateway: otpGateway,
  );
  if (verified) {
    await authService.markPhoneVerified();
  }
  return verified;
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
      ? account.formattedPhone
      : account.email;
  final masked = mode == OtpChannelMode.verifyPhone
      ? account.maskedPhone
      : account.maskedEmail;

  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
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
        'We found existing My Money records, balances, and preferences saved '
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
