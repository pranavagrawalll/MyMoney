import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/gst/gstin_validator.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

class GstAwarenessScreen extends StatefulWidget {
  final VoidCallback? onScanBill;
  final VoidCallback? onOpenCoinsWallet;

  const GstAwarenessScreen({
    super.key,
    this.onScanBill,
    this.onOpenCoinsWallet,
  });

  @override
  State<GstAwarenessScreen> createState() => _GstAwarenessScreenState();
}

class _GstAwarenessScreenState extends State<GstAwarenessScreen> {
  final _gstinController = TextEditingController();
  GstinValidationResult? _result;

  @override
  void dispose() {
    _gstinController.dispose();
    super.dispose();
  }

  Future<void> _openOptionalPortal(String url) async {
    final l10n = AppLocalizations.of(context);
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l10n.gstLinkUnavailable)));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.gstLinkUnavailable)));
    }
  }

  String _issueMessage(AppLocalizations l10n, GstinValidationIssue issue) {
    return switch (issue) {
      GstinValidationIssue.length => l10n.gstinIssueLength,
      GstinValidationIssue.format => l10n.gstinIssueFormat,
      GstinValidationIssue.stateCode => l10n.gstinIssueState,
      GstinValidationIssue.pan => l10n.gstinIssuePan,
      GstinValidationIssue.entityCode => l10n.gstinIssueEntity,
      GstinValidationIssue.registrationMarker => l10n.gstinIssueMarker,
      GstinValidationIssue.checkDigit => l10n.gstinIssueCheckDigit,
    };
  }

  String _constitutionLabel(
    AppLocalizations l10n,
    GstConstitutionType? type,
    String? code,
  ) {
    final base = switch (type) {
      GstConstitutionType.individual => l10n.gstConstitutionIndividual,
      GstConstitutionType.company => l10n.gstConstitutionCompany,
      GstConstitutionType.huf => l10n.gstConstitutionHuf,
      GstConstitutionType.partnership => l10n.gstConstitutionPartnership,
      GstConstitutionType.aop => l10n.gstConstitutionAop,
      GstConstitutionType.trust => l10n.gstConstitutionTrust,
      GstConstitutionType.boi => l10n.gstConstitutionBoi,
      GstConstitutionType.localAuthority => l10n.gstConstitutionLocalAuthority,
      GstConstitutionType.artificialJuridical =>
        l10n.gstConstitutionArtificialJuridical,
      GstConstitutionType.government => l10n.gstConstitutionGovernment,
      _ => l10n.gstConstitutionOther,
    };
    return code == null ? base : '$base (PAN: $code)';
  }

  void _validateGstin([String? preset]) {
    if (preset != null) {
      _gstinController.text = preset;
    }
    setState(() {
      _result = GstinValidator.validate(_gstinController.text);
    });
  }

  Future<void> _openInAppDocSheet({
    required String title,
    required IconData icon,
    required List<({String heading, String body})> sections,
  }) async {
    final theme = Theme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (ctx, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.12,
                  ),
                  foregroundColor: theme.colorScheme.primary,
                  child: Icon(icon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final sec in sections) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sec.heading,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(sec.body, style: const TextStyle(height: 1.45)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final result = _result;
    final isValid = result != null && result.isValid;

    final derivedCategoryTitle = isValid
        ? _constitutionLabel(
            l10n,
            result.constitutionType,
            result.constitutionCode,
          )
        : l10n.gstAutoDerivedTitle;
    final derivedCategoryBody = isValid
        ? l10n.gstAutoDerivedValidBody(
            result.pan ?? '—',
            result.entityRegistrationNumber ?? 1,
            result.stateName ?? '—',
          )
        : l10n.gstAutoDerivedDefaultBody;

    final summaryRows = <({String field, String value})>[
      (
        field: l10n.gstFieldGstin,
        value: result == null
            ? l10n.gstPendingInput
            : result.normalizedGstin,
      ),
      (
        field: l10n.gstFieldLegalName,
        value: l10n.gstLivePortalRequiredNote,
      ),
      (
        field: l10n.gstFieldTradeName,
        value: l10n.gstLivePortalRequiredNote,
      ),
      (
        field: l10n.gstFieldRegistrationDate,
        value: l10n.gstLivePortalRequiredNote,
      ),
      (
        field: l10n.gstFieldConstitution,
        value: isValid
            ? _constitutionLabel(
                l10n,
                result.constitutionType,
                result.constitutionCode,
              )
            : l10n.gstPendingValidGstin,
      ),
      (
        field: l10n.gstFieldGstinStatus,
        value: result == null
            ? l10n.gstStatusNotChecked
            : (isValid
                  ? l10n.gstStatusChecksumValid
                  : _issueMessage(l10n, result.issue!)),
      ),
      (
        field: l10n.gstFieldTaxpayerType,
        value: isValid
            ? l10n.gstTaxpayerAutoClassificationValue
            : l10n.gstTaxpayerDefaultClassificationValue,
      ),
      (
        field: l10n.gstFieldJurisdictionState,
        value: isValid
            ? '${result.stateCode} — ${result.stateName}'
            : l10n.gstPendingValidGstin,
      ),
      (
        field: l10n.gstFieldPrincipalPlace,
        value: isValid
            ? l10n.gstPrincipalPlaceDerived(result.stateName ?? '')
            : l10n.gstLivePortalRequiredNote,
      ),
      (
        field: l10n.gstFieldAadhaarKyc,
        value: l10n.gstLivePortalRequiredNote,
      ),
      (
        field: l10n.gstFieldCoreActivity,
        value: l10n.gstLivePortalRequiredNote,
      ),
      (
        field: l10n.gstFieldPanAndRegCount,
        value: isValid
            ? '${result.pan} · #${result.entityRegistrationNumber ?? 1}'
            : l10n.gstPendingValidGstin,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gstToolsTitle)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, _) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color.withValues(alpha: 0.13),
                          theme.colorScheme.surface,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: color.withValues(alpha: 0.12),
                          foregroundColor: color,
                          child: const Icon(Icons.receipt_long_rounded),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.gstCheckerTitle,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(l10n.gstToolsSubtitle),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _gstinController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 15,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                    ],
                    onChanged: (value) {
                      if (value.trim().length == 15) {
                        _validateGstin();
                      }
                    },
                    decoration: InputDecoration(
                      labelText: l10n.gstinInputLabel,
                      hintText: '27AAPFU0939F1ZV',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _validateGstin,
                        icon: const Icon(Icons.fact_check_outlined),
                        label: Text(l10n.gstinValidateButton),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _validateGstin('27AAPFU0939F1ZV'),
                        icon: const Icon(Icons.auto_fix_high_outlined, size: 17),
                        label: Text(l10n.gstTrySampleLabel),
                      ),
                    ],
                  ),
                  if (result != null) ...[
                    const SizedBox(height: 12),
                    _ResultCard(
                      valid: result.isValid,
                      title: result.isValid
                          ? l10n.gstinFormatValid
                          : _issueMessage(l10n, result.issue!),
                      subtitle: result.isValid
                          ? l10n.gstinStateCodeDetails(
                              result.normalizedGstin.substring(0, 2),
                              result.stateName ?? '',
                            )
                          : l10n.gstinNoRegistrationLookup,
                    ),
                  ],
                  const SizedBox(height: 18),
                  // Direct auto-derived taxpayer classification card (no user dropdown!)
                  _GuidanceCard(
                    title: derivedCategoryTitle,
                    body: derivedCategoryBody,
                    icon: Icons.verified_user_outlined,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.gstSummaryTableTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _GstSummaryTable(rows: summaryRows),
                  const SizedBox(height: 18),
                  Text(
                    l10n.gstInAppDocsTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _InAppDocCard(
                    icon: Icons.pin_outlined,
                    title: l10n.gstDocAnatomyTitle,
                    subtitle: l10n.gstDocAnatomySubtitle,
                    onTap: () => _openInAppDocSheet(
                      title: l10n.gstDocAnatomyTitle,
                      icon: Icons.pin_outlined,
                      sections: [
                        (
                          heading: l10n.gstDocAnatomySec1Heading,
                          body: l10n.gstDocAnatomySec1Body,
                        ),
                        (
                          heading: l10n.gstDocAnatomySec2Heading,
                          body: l10n.gstDocAnatomySec2Body,
                        ),
                      ],
                    ),
                  ),
                  _InAppDocCard(
                    icon: Icons.rule_folder_outlined,
                    title: l10n.gstDocSchemesTitle,
                    subtitle: l10n.gstDocSchemesSubtitle,
                    onTap: () => _openInAppDocSheet(
                      title: l10n.gstDocSchemesTitle,
                      icon: Icons.rule_folder_outlined,
                      sections: [
                        (
                          heading: l10n.gstTypeRegular,
                          body: l10n.gstTypeRegularGuidance,
                        ),
                        (
                          heading: l10n.gstTypeComposition,
                          body: l10n.gstTypeCompositionGuidance,
                        ),
                        (
                          heading: l10n.gstTypeOther,
                          body: l10n.gstTypeOtherGuidance,
                        ),
                      ],
                    ),
                  ),
                  _InAppDocCard(
                    icon: Icons.receipt_long_outlined,
                    title: l10n.gstDocInvoiceChecklistTitle,
                    subtitle: l10n.gstDocInvoiceChecklistSubtitle,
                    onTap: () => _openInAppDocSheet(
                      title: l10n.gstDocInvoiceChecklistTitle,
                      icon: Icons.receipt_long_outlined,
                      sections: [
                        (
                          heading: l10n.gstDocChecklistSec1Heading,
                          body: l10n.gstDocChecklistSec1Body,
                        ),
                        (
                          heading: l10n.gstDocChecklistSec2Heading,
                          body: l10n.gstDocChecklistSec2Body,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Optional secondary external link ONLY for live CAPTCHA-gated GSTN lookup
                  _GuidanceCard(
                    title: l10n.gstOnlineLookupTitle,
                    body: l10n.gstOptionalPortalNote,
                    icon: Icons.public_rounded,
                    actionLabel: l10n.gstOpenOfficialSearch,
                    onAction: () => _openOptionalPortal(
                      'https://services.gst.gov.in/services/searchtp',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.gstDisclaimer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (widget.onScanBill != null ||
                      widget.onOpenCoinsWallet != null)
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        if (widget.onScanBill != null)
                          FilledButton.tonalIcon(
                            onPressed: widget.onScanBill,
                            icon: const Icon(Icons.document_scanner_outlined),
                            label: Text(l10n.gstScanBillAction),
                          ),
                        if (widget.onOpenCoinsWallet != null)
                          OutlinedButton.icon(
                            onPressed: widget.onOpenCoinsWallet,
                            icon: const Icon(Icons.monetization_on_outlined),
                            label: Text(l10n.gstOpenCoinsAction),
                          ),
                      ],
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

class _GstSummaryTable extends StatelessWidget {
  final List<({String field, String value})> rows;

  const _GstSummaryTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = theme.colorScheme.outline.withValues(alpha: 0.25);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(0.42),
          1: FlexColumnWidth(0.58),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: border, width: 0.8),
          verticalInside: BorderSide(color: border, width: 0.8),
        ),
        children: [
          for (var i = 0; i < rows.length; i++)
            TableRow(
              decoration: BoxDecoration(
                color: i.isEven
                    ? theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.24,
                      )
                    : Colors.transparent,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Text(
                    rows[i].field,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Text(
                    rows[i].value,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final bool valid;
  final String title;
  final String subtitle;

  const _ResultCard({
    required this.valid,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final color = valid
        ? const Color(0xFF087F5B)
        : Theme.of(context).colorScheme.error;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            valid ? Icons.verified_outlined : Icons.error_outline,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(subtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuidanceCard extends StatelessWidget {
  final String title;
  final String body;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _GuidanceCard({
    required this.title,
    required this.body,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(body, style: const TextStyle(height: 1.4)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InAppDocCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _InAppDocCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.menu_book_rounded, size: 18),
        onTap: onTap,
      ),
    );
  }
}
