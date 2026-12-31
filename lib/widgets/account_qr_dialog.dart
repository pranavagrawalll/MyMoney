import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/models/household_group.dart';
import 'package:mymoney/services/group_splitting_service.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Shared high-contrast, reliably scannable QR card widget.
/// Always uses an explicit [SizedBox] with pure white quiet zone and dark
/// modules so rendering never collapses inside dialogs or fails camera scans.
class ScannableQrCard extends StatelessWidget {
  final String payload;
  final double size;
  final Key? qrKey;

  const ScannableQrCard({
    super.key,
    required this.payload,
    this.size = 200,
    this.qrKey,
  });

  @override
  Widget build(BuildContext context) {
    final safePayload = payload.trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD1D5DB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: safePayload.isEmpty
            ? const Center(
                child: Text(
                  'QR data unavailable',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF374151), fontSize: 12),
                ),
              )
            : QrImageView(
                key: qrKey,
                data: safePayload,
                version: QrVersions.auto,
                size: size,
                padding: const EdgeInsets.all(6),
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                gapless: false,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF111827),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF111827),
                ),
                errorStateBuilder: (context, error) => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 36,
                          color: Color(0xFF991B1B),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Could not generate QR code.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF374151),
                            fontSize: 12,
                          ),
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

/// Displays a user account's unique QR code so friends can scan to send a
/// friend request or add them to Group Splitting expenses.
Future<void> showAccountQrDialog(
  BuildContext context, {
  required UserAccount account,
  Color accentColor = const Color(0xFF064635),
}) {
  final payload = GroupSplittingService.buildAccountQrPayload(account);
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Row(
        children: [
          Icon(Icons.qr_code_2_rounded),
          SizedBox(width: 8),
          Expanded(child: Text('My Friend & Group QR')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScannableQrCard(
            payload: payload,
            size: 200,
            qrKey: const ValueKey('account_qr_image'),
          ),
          const SizedBox(height: 12),
          Text(
            account.fullName,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          Text(
            '@${account.username}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          const Text(
            'Friends can scan this QR code to add you to a Group Split directly.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy_rounded, size: 17),
          label: const Text('Copy Invite Link'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: payload));
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('QR invite link copied.')),
              );
            }
          },
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: accentColor),
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

/// Displays a Group Splitting QR code so friends can scan to join [group].
Future<void> showGroupQrDialog(
  BuildContext context, {
  required HouseholdGroup group,
  String invitedBy = '',
  Color accentColor = const Color(0xFF064635),
}) {
  final payload = GroupSplittingService.buildGroupQrPayload(
    group,
    invitedBy: invitedBy,
  );
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          const Icon(Icons.qr_code_2_rounded),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Group QR · ${group.name}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScannableQrCard(
            payload: payload,
            size: 200,
            qrKey: const ValueKey('group_qr_image'),
          ),
          const SizedBox(height: 12),
          Text(
            group.name,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          Text(
            '${group.members.length} member${group.members.length == 1 ? '' : 's'}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          const Text(
            'Share or scan this QR code from Group Splitting → Join Group to join instantly.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy_rounded, size: 17),
          label: const Text('Copy Group Link'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: payload));
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Group QR link copied.')),
              );
            }
          },
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: accentColor),
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

/// Prompts the user to scan a QR code using the device camera (when supported)
/// or paste a `mymoney://friend?...` / `mymoney://group?...` QR link.
Future<String?> showScanQrPayloadDialog(
  BuildContext context, {
  required String title,
  required String hintText,
  String subtitle = 'Scan with your camera or paste a copied QR invite link.',
  Color accentColor = const Color(0xFF064635),
}) async {
  final ctrl = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          const Icon(Icons.qr_code_scanner_rounded),
          const SizedBox(width: 8),
          Expanded(child: Text(title)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(subtitle, style: Theme.of(ctx).textTheme.bodySmall),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            key: const ValueKey('qr_camera_scan_btn'),
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: const Text('Scan with Camera'),
            onPressed: () async {
              final scanned = await GroupSplittingService.instance
                  .tryScanNativeQrCode();
              if (!ctx.mounted) return;
              if (scanned != null && scanned.isNotEmpty) {
                Navigator.of(ctx).pop(scanned);
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Camera scanner unavailable on this device — paste the QR link below.',
                    ),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('qr_payload_input_field'),
            controller: ctrl,
            decoration: InputDecoration(
              labelText: 'QR Code / Invite Link',
              hintText: hintText,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Paste',
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                onPressed: () async {
                  final clip = await Clipboard.getData('text/plain');
                  if (clip?.text != null) {
                    ctrl.text = clip!.text!.trim();
                  }
                },
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('qr_payload_submit_btn'),
          style: FilledButton.styleFrom(backgroundColor: accentColor),
          onPressed: () {
            final trimmed = ctrl.text.trim();
            if (trimmed.isEmpty) return;
            Navigator.of(ctx).pop(trimmed);
          },
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  ctrl.dispose();
  return result;
}
