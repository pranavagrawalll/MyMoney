import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';
import 'package:mymoney/features/assistant/services/finance_assistant_service.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/l10n/app_localizations.dart';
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
  bool _isStreaming = false;
  bool _isLiveAi = false;
  String? _liveModel;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _assistant.close();
    super.dispose();
  }

  Future<void> _send([String? prompt, String? displayedQuestion]) async {
    final question = (prompt ?? _messageController.text).trim();
    if (question.isEmpty || _thinking) return;
    final visibleQuestion = (displayedQuestion ?? question).trim();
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
      _messages.add((isUser: true, text: visibleQuestion));
      _messages.add((isUser: false, text: ''));
      _thinking = true;
      _isStreaming = true;
    });
    final assistantIndex = _messages.length - 1;
    _scrollToEnd();
    final assistant = widget.assistant ?? _assistant;

    if (widget.assistant != null) {
      // Support injected test doubles that override reply()
      final reply = await assistant.reply(
        question: question,
        snapshot: widget.snapshot,
        transactions: widget.transactions,
        account: widget.account,
        conversationHistory: conversationHistory,
        responseLanguage: Localizations.localeOf(context).languageCode,
      );
      if (!mounted) return;
      setState(() {
        _messages[assistantIndex] = (isUser: false, text: reply);
        _thinking = false;
        _isStreaming = false;
        _isLiveAi = assistant.lastReplyWasLiveAi;
        _liveModel = assistant.lastModel;
      });
      _scrollToEnd();
      return;
    }

    final buffer = StringBuffer();
    await for (final event in assistant.replyStream(
      question: question,
      snapshot: widget.snapshot,
      transactions: widget.transactions,
      account: widget.account,
      conversationHistory: conversationHistory,
      responseLanguage: Localizations.localeOf(context).languageCode,
    )) {
      if (!mounted) return;
      if (event.textDelta.isNotEmpty) {
        buffer.write(event.textDelta);
        setState(() {
          _messages[assistantIndex] = (isUser: false, text: buffer.toString());
          if (event.isLiveAi) {
            _isLiveAi = true;
            _liveModel = event.model;
          }
        });
        _scrollToEnd();
      } else if (event.isLiveAi && !_isLiveAi) {
        setState(() {
          _isLiveAi = true;
          _liveModel = event.model;
        });
      }
      if (event.isDone) break;
    }
    if (!mounted) return;
    setState(() {
      _thinking = false;
      _isStreaming = false;
      _isLiveAi = assistant.lastReplyWasLiveAi;
      _liveModel = assistant.lastModel;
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
    final localizations = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.aiAssistantTitle),
        actions: [
          IconButton(
            tooltip: localizations.assistantClearChat,
            onPressed: _thinking
                ? null
                : () => setState(() {
                    _messages.clear();
                    _isLiveAi = false;
                    _liveModel = null;
                  }),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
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
                      localizations.assistantInformationalNotice,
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
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          final showCursor =
                              _isStreaming &&
                              !message.isUser &&
                              index == _messages.length - 1;
                          return _messageBubble(
                            message.isUser,
                            message.text,
                            isStreaming: showCursor,
                          );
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
                          decoration: InputDecoration(
                            hintText: localizations.assistantInputHint,
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: localizations.assistantSendMessage,
                        onPressed: _thinking ? null : _send,
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onOpenTerms,
                child: Text(localizations.assistantTermsAndRisk),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcome(ThemeData theme) {
    final localizations = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          localizations.assistantWelcomeTitle,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          localizations.assistantWelcomeDescription,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _statusBadge(ThemeData theme) {
    final localizations = AppLocalizations.of(context);
    final tooltipMessage = _isLiveAi
        ? _liveModel == null
              ? localizations.assistantLiveConnected
              : localizations.assistantLiveConnectedModel(_liveModel!)
        : localizations.assistantLocalAnalyzerTooltip;
    return Tooltip(
      message: tooltipMessage,
      child: AnimatedSwitcher(
        duration: MotionTokens.resolveDuration(context, MotionTokens.fast),
        child: Chip(
          key: ValueKey('assistant_badge_${_isLiveAi ? 'live' : 'local'}'),
          avatar: Icon(
            _isLiveAi ? Icons.cloud_done_outlined : Icons.phone_android_rounded,
            size: 16,
            color: _isLiveAi
                ? theme.colorScheme.primary
                : theme.colorScheme.secondary,
          ),
          label: Text(
            _isLiveAi
                ? localizations.assistantLiveStatus
                : localizations.assistantLocalStatus,
          ),
          visualDensity: VisualDensity.compact,
          side: BorderSide(
            color:
                (_isLiveAi
                        ? theme.colorScheme.primary
                        : theme.colorScheme.secondary)
                    .withValues(alpha: .35),
          ),
        ),
      ),
    );
  }

  Widget _quickPromptChips() {
    final localizations = AppLocalizations.of(context);
    final prompts = <({String label, String question})>[
      (
        label: localizations.assistantPromptSpending,
        question: 'Analyze my spending',
      ),
      (
        label: localizations.assistantPromptMonthlyBreakdown,
        question: 'Show my monthly breakdown',
      ),
      (
        label: localizations.assistantPromptSavingsRate,
        question: 'Check my savings rate',
      ),
      (
        label: localizations.assistantPromptBudgetComparison,
        question: 'Compare budget vs actual',
      ),
      (
        label: localizations.assistantPromptEmergencyRunway,
        question: 'Estimate emergency runway',
      ),
      (
        label: localizations.assistantPromptUpcomingAutopays,
        question: 'Review upcoming autopays',
      ),
      (label: localizations.assistantPromptRefunds, question: 'Check refunds'),
      (
        label: localizations.assistantPromptMetalPrices,
        question: 'Gold, Silver & Copper prices',
      ),
      (
        label: localizations.assistantPromptSaveMore,
        question: 'How can I save more?',
      ),
      (
        label: localizations.assistantPromptPlanAmount,
        question: 'Plan my ₹10L',
      ),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          for (final prompt in prompts)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ActionChip(
                label: Text(prompt.label),
                onPressed: _thinking
                    ? null
                    : () => _send(prompt.question, prompt.label),
              ),
            ),
        ],
      ),
    );
  }

  Widget _messageBubble(bool isUser, String text, {bool isStreaming = false}) {
    final theme = Theme.of(context);
    const emerald = Color(0xFF064635);
    final liquidGlass = LiquidGlassScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final receivedSurface = liquidGlass
        ? theme.colorScheme.surface.withValues(alpha: isDark ? 0.30 : 0.36)
        : (isDark ? theme.colorScheme.surfaceContainerHigh : Colors.white);
    final duration = MotionTokens.resolveDuration(context, MotionTokens.normal);
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: duration == Duration.zero ? 1.0 : 0.0,
          end: 1.0,
        ),
        duration: duration,
        curve: MotionTokens.easeOut,
        builder: (context, progress, child) => Opacity(
          opacity: progress.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              isUser ? (1 - progress) * 12 : -(1 - progress) * 12,
              (1 - progress) * 8,
            ),
            child: child,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 8),
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: emerald.withValues(alpha: .12),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: emerald,
                    ),
                  ),
                ),
              ],
              Flexible(
                child: Container(
                  key: ValueKey(
                    '${isUser ? 'user' : 'assistant'}-message-bubble',
                  ),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? emerald : receivedSurface,
                    border: isUser
                        ? null
                        : Border.all(color: emerald.withValues(alpha: .28)),
                    borderRadius: isUser
                        ? const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                            bottomLeft: Radius.circular(16),
                            bottomRight: Radius.circular(5),
                          )
                        : BorderRadius.circular(16),
                  ),
                  child: isUser
                      ? Text(
                          text,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (text.isEmpty && isStreaming)
                              const _StreamingCursor(showLabel: true)
                            else ...[
                              _markdownContent(text),
                              if (isStreaming)
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: _StreamingCursor(),
                                ),
                            ],
                            if (!isStreaming)
                              Align(
                                alignment: Alignment.centerRight,
                                child: IconButton(
                                  tooltip: AppLocalizations.of(context)
                                      .assistantCopyReply,
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: text),
                                    );
                                    if (!mounted) return;
                                    ScaffoldMessenger.maybeOf(context)
                                        ?.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              AppLocalizations.of(context)
                                                  .assistantReplyCopied,
                                            ),
                                          ),
                                        );
                                  },
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 17,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Streaming cursor replaces the old buffering spinner.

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
              color: LiquidGlassScope.of(context)
                  ? theme.colorScheme.surface.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.22 : 0.26,
                    )
                  : theme.colorScheme.surface,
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

class _StreamingCursor extends StatefulWidget {
  final bool showLabel;
  const _StreamingCursor({this.showLabel = false});

  @override
  State<_StreamingCursor> createState() => _StreamingCursorState();
}

class _StreamingCursorState extends State<_StreamingCursor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showLabel) ...[
          Text(
            AppLocalizations.of(context).assistantThinking,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 4),
        ],
        FadeTransition(
          opacity: Tween<double>(begin: 0.25, end: 1.0).animate(_controller),
          child: Text(
            '▍',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }
}
