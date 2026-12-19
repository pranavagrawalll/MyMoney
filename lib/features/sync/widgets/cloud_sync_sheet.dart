import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';

/// Free-tier Supabase / SMTP-SMS Relay setup dialog shared between Account
/// settings and live OTP delivery configuration.
Future<CloudSyncConfig?> showCloudAndOtpConfigDialog({
  required BuildContext context,
}) async {
  final current = await CloudSyncConfig.load();
  if (!context.mounted) return null;

  final urlCtrl = TextEditingController(text: current.supabaseUrl);
  final keyCtrl = TextEditingController(text: current.supabaseAnonKey);
  final webhookCtrl = TextEditingController(text: current.otpWebhookUrl);
  var autoSync = current.autoSyncEnabled;

  final saved = await showDialog<CloudSyncConfig>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (context, setModalState) {
        final theme = Theme.of(context);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(Icons.cloud_sync_outlined, color: Color(0xFF047857)),
              SizedBox(width: 10),
              Expanded(child: Text('Cloud Sync & Live OTP Setup')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connect a free-tier Supabase project (Email/SMS OTP + Postgres RLS Sync across macOS, Android & Web), or set an HTTPS SMTP/SMS OTP webhook.',
                  style: TextStyle(
                    fontSize: 12.8,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Supabase Project URL',
                    hintText: 'https://your-project.supabase.co',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: keyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Supabase Anon Key',
                    hintText: 'eyJhbGciOi...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: webhookCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Optional SMTP / SMS OTP Webhook URL',
                    hintText: 'https://otp-relay.example.workers.dev',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Auto-sync changes when online',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  value: autoSync,
                  onChanged: (v) => setModalState(() => autoSync = v),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(
                        text: CloudSyncService.supabaseRlsSchemaSql,
                      ),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Copied Supabase Postgres RLS schema SQL to clipboard.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy Supabase RLS SQL'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
                foregroundColor: const Color(0xFFF6E6B4),
              ),
              onPressed: () async {
                final next = CloudSyncConfig(
                  supabaseUrl: urlCtrl.text.trim(),
                  supabaseAnonKey: keyCtrl.text.trim(),
                  otpWebhookUrl: webhookCtrl.text.trim(),
                  autoSyncEnabled: autoSync,
                );
                await next.save();
                if (dialogCtx.mounted) {
                  Navigator.of(dialogCtx).pop(next);
                }
              },
              child: const Text('Save Settings'),
            ),
          ],
        );
      },
    ),
  );

  urlCtrl.dispose();
  keyCtrl.dispose();
  webhookCtrl.dispose();
  return saved;
}
