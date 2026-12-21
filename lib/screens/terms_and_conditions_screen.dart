import 'package:material_ui/material_ui.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  static const version = 'Version 1.0 · Effective 21 December 2026';

  static const List<(String, String)> sections = [
    (
      '1. Development and beta notice',
      'MyMoney is in active development and beta testing. The app is provided “as is” and “as available”, without warranties of any kind, express or implied. We do not warrant uninterrupted availability, error-free operation, or that every feature will meet every user’s requirements. Features, data formats, and availability may change as development continues.',
    ),
    (
      '2. Not financial, investment, tax, or banking advice',
      'MyMoney is a personal finance tracking and educational tool. It is not a SEBI-registered investment adviser, broker, bank, or tax consultant. Suggestions, historical statistics, calculations, and AI assistant responses are informational only, may be incomplete or inaccurate, and are not personalized professional advice. No statement in the app guarantees accuracy, profit, or future performance.',
    ),
    (
      '3. Market risk and your responsibility',
      'Investments—including stocks, IPOs, gold, silver, mutual funds, index funds, fixed deposits, and recurring deposits—carry risks that vary by product and provider. Market-linked investments can lose value; past performance is not a reliable indicator of future results. You are responsible for independent research and due diligence and should consult a SEBI-registered or otherwise qualified financial professional before making decisions.',
    ),
    (
      '4. Data accuracy and user decisions',
      'You are responsible for entering, reviewing, and maintaining accurate records and for independently verifying balances, imports, budgets, calculations, and third-party data. Do not rely on the app as the only copy of important financial or tax records. Decisions and actions taken using MyMoney are your responsibility.',
    ),
    (
      '5. Limitation of liability and indemnification',
      'To the maximum extent permitted by applicable law, MyMoney, its creator/developer, and contributors are not liable for direct, indirect, incidental, special, consequential, or other loss or damage—including financial loss, missed gains, data discrepancies or loss, tax issues, or mishaps—arising from use of or inability to use the app, reliance on suggestions or AI outputs, or third-party integrations. To the extent allowed by applicable law, you agree to indemnify, defend, and hold harmless MyMoney, its creator/developer, and contributors against third-party claims, liabilities, damages, and reasonable costs arising from your unlawful use or misuse of the app or your violation of these terms.',
    ),
    (
      '6. Third-party services and privacy',
      'Authentication, messaging, cloud sync, file handling, and external information may rely on third-party services, including Supabase, WhatsApp/Twilio, app stores, and market-data providers. Those services are governed by their own terms, availability, and privacy practices. MyMoney does not control their operation. Review the applicable provider terms and avoid sharing information you do not want processed by a connected service.',
    ),
    (
      '7. Updates to these terms',
      'We may revise these terms as MyMoney evolves. The current version and effective date will be shown in the app. Continued use after an update means you acknowledge the updated terms; where required, we will request renewed acceptance.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Risk Disclosure')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(version, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Text(
                'Please read these terms carefully before using MyMoney.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              for (final section in sections) ...[
                Text(
                  section.$1,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  section.$2,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                const SizedBox(height: 18),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Before full commercial launch, the developer should have this wording reviewed by a qualified lawyer for the applicable jurisdictions.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
