import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/feedback/services/feedback_submission_service.dart';
import 'package:mymoney/theme/app_theme.dart';

class FeedbackScreen extends StatefulWidget {
  final UserAccount account;
  final ThemePalette palette;
  final FeedbackSubmissionService? submissionService;

  const FeedbackScreen({
    super.key,
    required this.account,
    required this.palette,
    this.submissionService,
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

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _emailController = TextEditingController();
  final _service = FeedbackSubmissionService();
  String _type = _types.first;
  int? _rating;
  bool _includeEmail = false;
  bool _submitting = false;
  bool _submitted = false;
  Uint8List? _screenshot;
  String? _screenshotName;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.account.email;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _emailController.dispose();
    if (widget.submissionService == null) _service.close();
    super.dispose();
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

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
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
      setState(() => _submitted = true);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback & Feature Requests')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: _submitted ? _confirmation(theme) : _form(theme),
          ),
        ),
      ),
    );
  }

  Widget _form(ThemeData theme) => Form(
    key: _formKey,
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
        Row(
          children: [
            const Text('Optional rating'),
            const SizedBox(width: 8),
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
        OutlinedButton.icon(
          onPressed: _submitting ? null : _pickScreenshot,
          icon: Icon(
            _screenshot == null
                ? Icons.add_photo_alternate_outlined
                : Icons.check_circle_outline_rounded,
          ),
          label: Text(
            _screenshotName ?? 'Attach optional screenshot (max 3 MB)',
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
              icon: const Icon(Icons.close_rounded),
              label: const Text('Remove image'),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send_rounded),
          label: Text(_submitting ? 'Submitting…' : 'Submit feedback'),
        ),
      ],
    ),
  );

  Widget _confirmation(ThemeData theme) => Center(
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
