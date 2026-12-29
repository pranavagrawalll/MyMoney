import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/feedback/services/feedback_submission_service.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

enum FeedbackScreenMode { feedback, support }

class FeedbackScreen extends StatefulWidget {
  final UserAccount account;
  final ThemePalette palette;
  final FeedbackSubmissionService? submissionService;
  final FeedbackScreenMode initialMode;
  final bool helpSupportEnabled;

  const FeedbackScreen({
    super.key,
    required this.account,
    required this.palette,
    this.submissionService,
    this.initialMode = FeedbackScreenMode.feedback,
    this.helpSupportEnabled = true,
  });

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  static const _types = [
    'Bug Report',
    'Feature Request',
    'UI/UX Suggestion',
    'General Feedback',
  ];

  final _feedbackFormKey = GlobalKey<FormState>();
  final _supportFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _emailController = TextEditingController();
  final _supportSummaryController = TextEditingController();
  final List<TextEditingController> _bulletControllers = [
    TextEditingController(),
  ];
  final _service = FeedbackSubmissionService();

  late FeedbackScreenMode _mode;
  String _type = _types.first;
  String _supportCategory = FeedbackSubmissionService.supportCategories.first;
  int? _rating;
  bool _includeEmail = false;
  bool _submitting = false;
  bool _submitted = false;
  SupportSubmissionResult? _supportResult;
  Uint8List? _screenshot;
  String? _screenshotName;

  String _feedbackTypeLabel(AppLocalizations localizations, String type) =>
      switch (type) {
        'Bug Report' => localizations.feedbackBugReport,
        'Feature Request' => localizations.feedbackFeatureRequest,
        'UI/UX Suggestion' => localizations.feedbackUiUxSuggestion,
        'General Feedback' => localizations.feedbackGeneralFeedback,
        _ => type,
      };

  String _supportCategoryLabel(AppLocalizations localizations, String type) =>
      switch (type) {
        'Sync' => localizations.feedbackSyncCategory,
        'Balance' => localizations.feedbackBalanceCategory,
        'Transactions' => localizations.feedbackTransactionsCategory,
        'Investments' => localizations.feedbackInvestmentsCategory,
        'Bills' => localizations.feedbackBillsCategory,
        'Account' => localizations.feedbackAccountCategory,
        'Other' => localizations.feedbackOtherCategory,
        _ => type,
      };

  @override
  void initState() {
    super.initState();
    _mode = widget.helpSupportEnabled
        ? widget.initialMode
        : FeedbackScreenMode.feedback;
    _emailController.text = widget.account.email;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _emailController.dispose();
    _supportSummaryController.dispose();
    for (final c in _bulletControllers) {
      c.dispose();
    }
    if (widget.submissionService == null) _service.close();
    super.dispose();
  }

  void _addBulletPoint() {
    if (_bulletControllers.length >= 10) {
      _showMessage(AppLocalizations.of(context).feedbackMaxIssuePoints(10));
      return;
    }
    setState(() => _bulletControllers.add(TextEditingController()));
  }

  void _removeBulletPoint(int index) {
    if (_bulletControllers.length <= 1) {
      _bulletControllers.first.clear();
      return;
    }
    final removed = _bulletControllers.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _pickScreenshot() async {
    final localizations = AppLocalizations.of(context);
    try {
      final files = await AppLockService.instance.runWithExternalPickerGuard(
        () => FilePicker.pickFiles(type: FileType.image),
      );
      if (files.isEmpty) return;
      final file = files.first;
      final fileLength = file.lengthSync() ?? await file.length();
      if (fileLength == null || fileLength > 3 * 1024 * 1024) {
        _showMessage(localizations.feedbackImageTooLarge('3 MB'));
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _showMessage(localizations.feedbackImageReadError);
        return;
      }
      setState(() {
        _screenshot = bytes;
        _screenshotName = file.name;
      });
    } catch (_) {
      _showMessage(localizations.feedbackImagePickerError);
    }
  }

  Future<void> _submitFeedback() async {
    if (_submitting || !_feedbackFormKey.currentState!.validate()) return;
    if (_includeEmail && !_validEmail(_emailController.text.trim())) {
      _showMessage(AppLocalizations.of(context).feedbackEmailPromptValidation);
      return;
    }
    setState(() => _submitting = true);
    try {
      await (widget.submissionService ?? _service).submit(
        account: widget.account,
        type: _type,
        title: _titleController.text,
        message: _messageController.text,
        rating: _rating,
        contactEmail: _includeEmail ? _emailController.text : null,
        screenshot: _screenshot,
        screenshotName: _screenshotName,
      );
      if (!mounted) return;
      setState(() {
        _submitted = true;
        _supportResult = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).feedbackThankYouSnack),
        ),
      );
    } catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitSupport() async {
    if (_submitting || !_supportFormKey.currentState!.validate()) return;
    final points = _bulletControllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    if (points.isEmpty) {
      _showMessage(AppLocalizations.of(context).feedbackIssuePointValidation);
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await (widget.submissionService ?? _service)
          .submitSupportRequest(
            account: widget.account,
            category: _supportCategory,
            summary: _supportSummaryController.text,
            bulletPoints: points,
            screenshot: _screenshot,
            screenshotName: _screenshotName,
          );
      if (!mounted) return;
      setState(() {
        _submitted = true;
        _supportResult = result;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)
                .feedbackSupportReady(result.referenceId),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          error
              .toString()
              .replaceFirst('Bad state: ', '')
              .replaceFirst('Invalid argument(s): ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _launchSupportEmail(Uri uri) async {
    final localizations = AppLocalizations.of(context);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showMessage(
          localizations.feedbackEmailAppUnavailable(
            FeedbackSubmissionService.supportEmail,
          ),
        );
      }
    } catch (_) {
      _showMessage(
        localizations.feedbackEmailDirect(
          FeedbackSubmissionService.supportEmail,
        ),
      );
    }
  }

  Future<void> _copySupportDetails(SupportSubmissionResult result) async {
    final localizations = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: result.formattedBody));
    _showMessage(localizations.feedbackCopiedToClipboard);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _validEmail(String value) =>
      value.length <= 254 &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _mode == FeedbackScreenMode.support
              ? localizations.feedbackHelpSupport
              : localizations.feedbackTitle,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: _submitted
                ? _confirmation(theme)
                : Column(
                    key: const ValueKey('feedback_active_shell'),
                    children: [
                      if (widget.helpSupportEnabled)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                          child: SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<FeedbackScreenMode>(
                              segments: [
                                ButtonSegment(
                                  value: FeedbackScreenMode.feedback,
                                  icon: Icon(
                                    Icons.rate_review_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    localizations.feedbackTab,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ButtonSegment(
                                  value: FeedbackScreenMode.support,
                                  icon: Icon(
                                    Icons.support_agent_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    localizations.feedbackHelpSupport,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              selected: {_mode},
                              onSelectionChanged: _submitting
                                  ? null
                                  : (selection) =>
                                        setState(() => _mode = selection.first),
                            ),
                          ),
                        ),
                      Expanded(
                        child: _mode == FeedbackScreenMode.feedback
                            ? _feedbackForm(theme)
                            : _supportForm(theme),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _feedbackForm(ThemeData theme) {
    final localizations = AppLocalizations.of(context);
    return Form(
      key: _feedbackFormKey,
      child: ListView(
        key: const ValueKey('feedback_form'),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Text(
            localizations.feedbackHeading,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: widget.palette.accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            localizations.feedbackPrivacyHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: InputDecoration(
              labelText: localizations.feedbackTypeLabel,
              border: OutlineInputBorder(),
            ),
            items: _types
                .map(
                  (type) => DropdownMenuItem(
                    value: type,
                    child: Text(_feedbackTypeLabel(localizations, type)),
                  ),
                )
                .toList(),
            onChanged: _submitting
                ? null
                : (value) => setState(() => _type = value ?? _types.first),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text(localizations.feedbackOptionalRating),
              for (var star = 1; star <= 5; star++)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: star == 1
                      ? localizations.feedbackOneStar
                      : localizations.feedbackStarCount(star),
                  onPressed: _submitting
                      ? null
                      : () => setState(
                          () => _rating = _rating == star ? null : star,
                        ),
                  icon: Icon(
                    star <= (_rating ?? 0)
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: Colors.amber.shade700,
                  ),
                ),
              if (_rating != null)
                TextButton(
                  onPressed: () => setState(() => _rating = null),
                  child: Text(localizations.feedbackClear),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _titleController,
            maxLength: 120,
            decoration: InputDecoration(
              labelText: localizations.feedbackTitleLabel,
              border: OutlineInputBorder(),
            ),
            validator: (value) => (value?.trim().length ?? 0) < 3
                ? localizations.feedbackShortTitleValidation
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _messageController,
            minLines: 5,
            maxLines: 10,
            maxLength: 5000,
            decoration: InputDecoration(
              labelText: localizations.feedbackDetailsLabel,
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
            validator: (value) => (value?.trim().length ?? 0) < 10
                ? localizations.feedbackDetailsValidation
                : null,
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _includeEmail,
            onChanged: _submitting
                ? null
                : (value) => setState(() => _includeEmail = value),
            title: Text(localizations.feedbackAllowEmail),
            subtitle: Text(
              _includeEmail
                  ? localizations.feedbackEmailIncludedHint
                  : localizations.feedbackEmailExcludedHint,
            ),
          ),
          if (_includeEmail) ...[
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: localizations.feedbackContactEmail,
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  _includeEmail && !_validEmail(value?.trim() ?? '')
                  ? localizations.feedbackEmailValidation
                  : null,
            ),
            const SizedBox(height: 12),
          ],
          _screenshotPickerButton(),
          const SizedBox(height: 16),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: _submitting ? null : _submitFeedback,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                _submitting
                    ? localizations.feedbackSubmitting
                    : localizations.feedbackSubmitButton,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _supportForm(ThemeData theme) {
    final platform = FeedbackSubmissionService.currentPlatformLabel();
    final localizations = AppLocalizations.of(context);
    return Form(
      key: _supportFormKey,
      child: ListView(
        key: const ValueKey('support_form'),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Text(
            localizations.feedbackNeedHelpHeading,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: widget.palette.accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            localizations.feedbackSupportIntro(
              FeedbackSubmissionService.supportEmail,
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _supportCategory,
            decoration: InputDecoration(
              labelText: localizations.feedbackIssueCategory,
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: FeedbackSubmissionService.supportCategories
                .map(
                  (category) => DropdownMenuItem(
                    value: category,
                    child: Text(_supportCategoryLabel(localizations, category)),
                  ),
                )
                .toList(),
            onChanged: _submitting
                ? null
                : (value) => setState(
                    () => _supportCategory =
                        value ??
                        FeedbackSubmissionService.supportCategories.first,
                  ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _supportSummaryController,
            maxLength: 90,
            decoration: InputDecoration(
              labelText: localizations.feedbackShortSubject,
              hintText: localizations.feedbackSubjectHint,
              border: OutlineInputBorder(),
            ),
            validator: (value) => (value?.trim().length ?? 0) < 3
                ? localizations.feedbackSubjectValidation
                : null,
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                localizations.feedbackIssueDetails,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                onPressed: _submitting ? null : _addBulletPoint,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(localizations.feedbackAddPoint),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < _bulletControllers.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 14, right: 8),
                  child: Text(
                    '•',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: widget.palette.accent,
                    ),
                  ),
                ),
                Expanded(
                  child: TextFormField(
                    controller: _bulletControllers[i],
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: i == 0
                          ? localizations.feedbackFirstBulletHint
                          : localizations.feedbackNextBulletHint,
                      border: const OutlineInputBorder(),
                    ),
                    validator: i == 0
                        ? (value) {
                            final hasAny = _bulletControllers.any(
                              (c) => c.text.trim().isNotEmpty,
                            );
                            if (!hasAny) {
                              return localizations.feedbackIssuePointValidation;
                            }
                            return null;
                          }
                        : null,
                  ),
                ),
                if (_bulletControllers.length > 1)
                  IconButton(
                    tooltip: localizations.feedbackRemovePoint,
                    onPressed: _submitting ? null : () => _removeBulletPoint(i),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          _screenshotPickerButton(),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.palette.accent.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.palette.accent.withValues(alpha: 0.18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: widget.palette.accent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        localizations.feedbackNoSecretDiagnostics,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: widget.palette.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  localizations.feedbackAccountVersionPlatform(
                    widget.account.email.isEmpty
                        ? localizations.feedbackLocalProfile
                        : widget.account.email,
                    FeedbackSubmissionService.appVersion,
                    platform,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: _submitting ? null : _submitSupport,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.mail_outline_rounded),
              label: Text(
                _submitting
                    ? localizations.feedbackSendingTicket
                    : localizations.feedbackSendSupportQuery,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _screenshotPickerButton() {
    final localizations = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            onPressed: _submitting ? null : _pickScreenshot,
            icon: Icon(
              _screenshot == null
                  ? Icons.add_photo_alternate_outlined
                  : Icons.check_circle_outline_rounded,
            ),
            label: Text(
              _screenshotName ?? localizations.feedbackAttachScreenshot('3 MB'),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (_screenshot != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _submitting
                  ? null
                  : () => setState(() {
                      _screenshot = null;
                      _screenshotName = null;
                    }),
              icon: const Icon(Icons.close_rounded, size: 16),
              label: Text(localizations.feedbackRemoveImage),
            ),
          ),
      ],
    );
  }

  Widget _confirmation(ThemeData theme) {
    final support = _supportResult;
    final localizations = AppLocalizations.of(context);
    if (support != null) {
      return Center(
        key: const ValueKey('support_confirmation'),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: widget.palette.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.mark_email_read_rounded,
                  size: 36,
                  color: widget.palette.accent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                localizations.feedbackSupportRequestLogged,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: widget.palette.accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: widget.palette.accent.withValues(alpha: 0.25),
                  ),
                ),
                child: SelectableText(
                  localizations.feedbackReferenceId(support.referenceId),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: widget.palette.accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                support.emailDelivered
                    ? localizations.feedbackSupportEmailSent(
                        support.referenceId,
                        FeedbackSubmissionService.supportEmail,
                      )
                    : support.savedToCloud
                    ? localizations.feedbackSupportSaved(
                        support.referenceId,
                        FeedbackSubmissionService.supportEmail,
                      )
                    : localizations.feedbackSupportNeedsEmail(
                        support.referenceId,
                        FeedbackSubmissionService.supportEmail,
                      ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              if (!support.emailDelivered) ...[
                SizedBox(
                  width: 280,
                  height: 44,
                  child: FilledButton.icon(
                    onPressed: () => _launchSupportEmail(support.mailtoUri),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(localizations.feedbackOpenEmailApp),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _copySupportDetails(support),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: Text(localizations.feedbackCopyQuery),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(localizations.feedbackDone),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      key: const ValueKey('feedback_confirmation'),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 58,
              color: widget.palette.accent,
            ),
            const SizedBox(height: 14),
            Text(
              localizations.feedbackConfirmationThankYou,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              localizations.feedbackConfirmationSent,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(localizations.feedbackDone),
            ),
          ],
        ),
      ),
    );
  }
}
