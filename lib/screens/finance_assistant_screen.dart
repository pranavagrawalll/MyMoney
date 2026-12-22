import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/features/assistant/services/finance_assistant_service.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/suggestions/models/finance_suggestion_snapshot.dart';
import 'package:mymoney/models/ui_transaction.dart';
import 'package:mymoney/theme/app_theme.dart';

class FinanceAssistantScreen extends StatefulWidget {
  final UserAccount account;
  final FinanceSuggestionSnapshot snapshot;
  final List<Transaction> transactions;
  final ThemePalette palette;
  final VoidCallback onOpenTerms;
  final FinanceAssistantService? assistant;

  const FinanceAssistantScreen({
    super.key,
    required this.account,
    required this.snapshot,
    required this.transactions,
    required this.palette,
    required this.onOpenTerms,
    this.assistant,
  });

  @override
  State<FinanceAssistantScreen> createState() => _FinanceAssistantScreenState();
}

class _FinanceAssistantScreenState extends State<FinanceAssistantScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _assistant = FinanceAssistantService();
  final List<({bool isUser, String text})> _messages = [];
  bool _thinking = false;
  bool _isLiveAi = false;

  static const _prompts = [
    'Analyze my spending',
    'How can I save more?',
    'Review my portfolio',
    'Plan my ₹10L',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    if (widget.assistant == null) _assistant.close();
    super.dispose();
  }

  Future<void> _send([String? prompt]) async {
    final question = (prompt ?? _messageController.text).trim();
    if (question.isEmpty || _thinking) return;
    final conversationHistory = _messages
        .map(
          (message) => {
            'role': message.isUser ? 'user' : 'assistant',
            'text': message.text,
          },
        )
        .toList();
    _messageController.clear();
    setState(() {
      _messages.add((isUser: true, text: question));
      _thinking = true;
    });
    _scrollToEnd();
    final assistant = widget.assistant ?? _assistant;
    final reply = await assistant.reply(
      question: question,
      snapshot: widget.snapshot,
      transactions: widget.transactions,
      account: widget.account,
      conversationHistory: conversationHistory,
    );
    if (!mounted) return;
    setState(() {
      _messages.add((isUser: false, text: reply));
      _thinking = false;
      _isLiveAi = assistant.lastReplyWasLiveAi;
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: MotionTokens.normal,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('AI Finance Assistant')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: widget.palette.accent.withValues(alpha: 0.08),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informational only—double-check your records. A compact finance summary and your question are sent only to the server-side assistant when configured; otherwise answers use the local analyzer.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    _statusBadge(theme),
                  ],
                ),
              ),
              Expanded(
                child: _messages.isEmpty
                    ? _welcome(theme)
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length + (_thinking ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _messages.length) {
                            return _typingIndicator();
                          }
                          final message = _messages[index];
                          return _messageBubble(message.isUser, message.text);
                        },
                      ),
              ),
              _quickPromptChips(),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: const InputDecoration(
                            hintText: 'Ask about your saved finances…',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Send message',
                        onPressed: _thinking ? null : _send,
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onOpenTerms,
                child: const Text('Terms & Risk Disclosure'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcome(ThemeData theme) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      Text(
        'How can I help?',
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Ask about your recent expenses, monthly totals, budget, balance, or portfolio.',
        style: theme.textTheme.bodyMedium,
      ),
    ],
  );

  Widget _statusBadge(ThemeData theme) => Chip(
    avatar: Icon(
      _isLiveAi ? Icons.cloud_done_outlined : Icons.phone_android_rounded,
      size: 16,
      color: _isLiveAi
          ? theme.colorScheme.primary
          : theme.colorScheme.secondary,
    ),
    label: Text(_isLiveAi ? 'Live AI' : 'Local Analyzer'),
    visualDensity: VisualDensity.compact,
    side: BorderSide(
      color:
          (_isLiveAi ? theme.colorScheme.primary : theme.colorScheme.secondary)
              .withValues(alpha: .35),
    ),
  );

  Widget _quickPromptChips() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: Row(
      children: [
        for (final prompt in _prompts) ...[
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ActionChip(
              label: Text(prompt),
              onPressed: _thinking ? null : () => _send(prompt),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _messageBubble(bool isUser, String text) {
    final theme = Theme.of(context);
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: AnimatedSlide(
        offset: Offset.zero,
        duration: MotionTokens.normal,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: 1,
          duration: MotionTokens.normal,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 640),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: isUser
                  ? widget.palette.accent.withValues(alpha: 0.13)
                  : theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: isUser ? Text(text) : _markdownContent(text),
          ),
        ),
      ),
    );
  }

  Widget _typingIndicator() => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  );

  Widget _markdownContent(String markdown) {
    final theme = Theme.of(context);
    final lines = markdown.split('\n');
    final children = <Widget>[];
    List<String>? tableHeaders;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        children.add(const SizedBox(height: 5));
        continue;
      }
      if (line.startsWith('|') && line.endsWith('|')) {
        final cells = line
            .substring(1, line.length - 1)
            .split('|')
            .map((cell) => cell.trim())
            .toList();
        if (cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell))) {
          continue;
        }
        if (tableHeaders == null) {
          tableHeaders = cells;
          continue;
        }
        children.add(
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (var index = 0; index < cells.length; index++)
                  RichText(
                    text: TextSpan(
                      style: theme.textTheme.bodySmall,
                      children: [
                        TextSpan(
                          text:
                              '${tableHeaders[index < tableHeaders.length ? index : tableHeaders.length - 1]}: ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        ..._inlineMarkdownSpans(cells[index]),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
        continue;
      }
      tableHeaders = null;

      final heading = RegExp(r'^#{1,6}\s+').hasMatch(line);
      final bullet = RegExp(r'^(?:[-*+]\s+|\d+\.\s+)').hasMatch(line);
      final content = line
          .replaceFirst(RegExp(r'^#{1,6}\s+'), '')
          .replaceFirst(RegExp(r'^(?:[-*+]\s+|\d+\.\s+)'), '');
      final style = heading
          ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)
          : theme.textTheme.bodyMedium;
      children.add(
        Padding(
          padding: EdgeInsets.only(left: bullet ? 2 : 0, bottom: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (bullet)
                Padding(
                  padding: const EdgeInsets.only(right: 7, top: 7),
                  child: Icon(
                    Icons.circle,
                    size: 5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: style,
                    children: _inlineMarkdownSpans(content),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  List<InlineSpan> _inlineMarkdownSpans(String text) {
    final spans = <InlineSpan>[];
    final boldPattern = RegExp(r'\*\*(.+?)\*\*');
    var cursor = 0;
    for (final match in boldPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: text));
    return spans;
  }
}
