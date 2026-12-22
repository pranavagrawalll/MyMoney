import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/feedback/services/feedback_submission_service.dart';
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
      _showMessage('You can add up to 10 issue points per ticket.');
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
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isEmpty) return;
      final file = files.first;
      final fileLength = file.lengthSync() ?? await file.length();
      if (fileLength == null || fileLength > 3 * 1024 * 1024) {
        _showMessage('Choose an image that is 3 MB or smaller.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _showMessage('The selected image could not be read.');
        return;
      }
      setState(() {
        _screenshot = bytes;
        _screenshotName = file.name;
      });
    } catch (_) {
      _showMessage('Could not open the image picker.');
    }
  }

  Future<void> _submitFeedback() async {
    if (_submitting || !_feedbackFormKey.currentState!.validate()) return;
    if (_includeEmail && !_validEmail(_emailController.text.trim())) {
      _showMessage('Enter a valid contact email or turn off email follow-up.');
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
        const SnackBar(content: Text('Thanks—your feedback was submitted.')),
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
      _showMessage('Add at least one bullet point describing the issue.');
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
          content: Text('Support request ${result.referenceId} ready.'),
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
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showMessage(
          'Could not open email app. Copy the query or email ${FeedbackSubmissionService.supportEmail}.',
        );
      }
    } catch (_) {
      _showMessage(
        'Could not open email app. Email ${FeedbackSubmissionService.supportEmail} directly.',
      );
    }
  }

  Future<void> _copySupportDetails(SupportSubmissionResult result) async {
    await Clipboard.setData(ClipboardData(text: result.formattedBody));
    _showMessage('Support details copied to clipboard.');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  bool _validEmail(String value) =>
      value.length <= 254 &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _mode == FeedbackScreenMode.support
              ? 'Help & Support'
              : 'Feedback & Feature Requests',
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
                              segments: const [
                                ButtonSegment(
                                  value: FeedbackScreenMode.feedback,
                                  icon: Icon(Icons.rate_review_outlined, size: 16),
                                  label: Text(
                                    'Feedback',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ButtonSegment(
                                  value: FeedbackScreenMode.support,
                                  icon: Icon(Icons.support_agent_rounded, size: 16),
                                  label: Text(
                                    'Help & Support',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              selected: {_mode},
                              onSelectionChanged: _submitting
                                  ? null
                                  : (selection) => setState(
                                      () => _mode = selection.first,
                                    ),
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

  Widget _feedbackForm(ThemeData theme) => Form(
    key: _feedbackFormKey,
    child: ListView(
      key: const ValueKey('feedback_form'),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        Text(
          'Help us make MyMoney better',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: widget.palette.accent,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Submissions are private to the development team and are stored securely.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<String>(
          initialValue: _type,
          decoration: const InputDecoration(
            labelText: 'Feedback type',
            border: OutlineInputBorder(),
          ),
          items: _types
              .map((type) => DropdownMenuItem(value: type, child: Text(type)))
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
            const Text('Optional rating'),
            for (var star = 1; star <= 5; star++)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: '$star star${star == 1 ? '' : 's'}',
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
                child: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _titleController,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
          ),
          validator: (value) => (value?.trim().length ?? 0) < 3
              ? 'Enter a short descriptive title.'
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _messageController,
          minLines: 5,
          maxLines: 10,
          maxLength: 5000,
          decoration: const InputDecoration(
            labelText: 'Details',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
          validator: (value) => (value?.trim().length ?? 0) < 10
              ? 'Please provide at least 10 characters.'
              : null,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _includeEmail,
          onChanged: _submitting
              ? null
              : (value) => setState(() => _includeEmail = value),
          title: const Text('Allow follow-up by email'),
          subtitle: Text(
            _includeEmail
                ? 'Your email is attached privately to this submission.'
                : 'Your profile email is not included.',
          ),
        ),
        if (_includeEmail) ...[
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Contact email',
              border: OutlineInputBorder(),
            ),
            validator: (value) =>
                _includeEmail && !_validEmail(value?.trim() ?? '')
                ? 'Enter a valid email address.'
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
            label: Text(_submitting ? 'Submitting…' : 'Submit feedback'),
          ),
        ),
      ],
    ),
  );

  Widget _supportForm(ThemeData theme) {
    final platform = FeedbackSubmissionService.currentPlatformLabel();
    return Form(
      key: _supportFormKey,
      child: ListView(
        key: const ValueKey('support_form'),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Text(
            'Need help with MyMoney?',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: widget.palette.accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'List your issue in quick bullet points. We save your ticket securely and route it to ${FeedbackSubmissionService.supportEmail}.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _supportCategory,
            decoration: const InputDecoration(
              labelText: 'Issue category',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: FeedbackSubmissionService.supportCategories
                .map(
                  (category) =>
                      DropdownMenuItem(value: category, child: Text(category)),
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
            decoration: const InputDecoration(
              labelText: 'Short subject',
              hintText: 'e.g., Balance mismatch after UPI transfer',
              border: OutlineInputBorder(),
            ),
            validator: (value) => (value?.trim().length ?? 0) < 3
                ? 'Enter a brief subject (at least 3 characters).'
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
                'Issue details (bullet points)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                onPressed: _submitting ? null : _addBulletPoint,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('Add another point'),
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
                          ? 'Describe what happened or what you expected…'
                          : 'Add another detail or step to reproduce…',
                      border: const OutlineInputBorder(),
                    ),
                    validator: i == 0
                        ? (value) {
                            final hasAny = _bulletControllers.any(
                              (c) => c.text.trim().isNotEmpty,
                            );
                            if (!hasAny) {
                              return 'Add at least one issue detail point.';
                            }
                            return null;
                          }
                        : null,
                  ),
                ),
                if (_bulletControllers.length > 1)
                  IconButton(
                    tooltip: 'Remove point',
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
                        'Diagnostics attached automatically (no secrets)',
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
                  'Account: ${widget.account.email.isEmpty ? 'Local profile' : widget.account.email}  •  '
                  'Version: ${FeedbackSubmissionService.appVersion}  •  '
                  'Platform: $platform',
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
                _submitting ? 'Sending ticket…' : 'Send Help & Support Query',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _screenshotPickerButton() => Column(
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
            _screenshotName ?? 'Attach optional screenshot (max 3 MB)',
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
            label: const Text('Remove image'),
          ),
        ),
    ],
  );

  Widget _confirmation(ThemeData theme) {
    final support = _supportResult;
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
                'Support Request Logged',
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
                  'Ref: ${support.referenceId}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: widget.palette.accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                support.statusMessage,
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
                    label: const Text('Open Email App'),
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
                    label: const Text('Copy Query'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: const Text('Done'),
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
              'Thank you for helping MyMoney improve.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your submission was securely sent to the development team.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
