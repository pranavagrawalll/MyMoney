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

  static const _prompts = [
    'How much did I spend on food this month?',
    'Where is my money going?',
    'What is my remaining balance?',
    'Summarize my investments.',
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
    _messageController.clear();
    setState(() {
      _messages.add((isUser: true, text: question));
      _thinking = true;
    });
    _scrollToEnd();
    final reply = await (widget.assistant ?? _assistant).reply(
      question: question,
      snapshot: widget.snapshot,
      transactions: widget.transactions,
      account: widget.account,
    );
    if (!mounted) return;
    setState(() {
      _messages.add((isUser: false, text: reply));
      _thinking = false;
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
                child: Text(
                  'Informational only—double-check your records. When configured, a compact finance summary and your question may be sent to the server-side AI provider; otherwise answers use a local rule-based analyzer.',
                  style: theme.textTheme.bodySmall,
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
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final prompt in _prompts)
            ActionChip(
              label: Text(prompt),
              onPressed: _thinking ? null : () => _send(prompt),
            ),
        ],
      ),
    ],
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
            child: Text(text),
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
}
