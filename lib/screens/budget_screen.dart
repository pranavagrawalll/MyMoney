import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/repositories/budget_repository.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/charts/chart_theme_helpers.dart';
import 'package:mymoney/widgets/charts/chart_zoom_controller.dart';
import 'package:mymoney/widgets/charts/interactive_chart_viewport.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';
import 'package:mymoney/widgets/undo_delete_toast.dart';

String _budgetCategoryLabel(AppLocalizations l10n, String category) =>
    switch (category) {
      'Food' => l10n.budgetCategoryFood,
      'Travel' => l10n.budgetCategoryTravel,
      'Personal' => l10n.budgetCategoryPersonal,
      'Work' => l10n.budgetCategoryWork,
      'Bills' => l10n.budgetCategoryBills,
      'Shopping' => l10n.budgetCategoryShopping,
      'Health' => l10n.budgetCategoryHealth,
      'Education' => l10n.budgetCategoryEducation,
      'Other' => l10n.budgetCategoryOther,
      _ => category,
    };

String _budgetPeriodLabel(AppLocalizations l10n, String period) =>
    switch (period) {
      'Weekly' => l10n.budgetPeriodWeekly,
      'Monthly' => l10n.budgetPeriodMonthly,
      'Yearly' => l10n.budgetPeriodYearly,
      'Custom' => l10n.budgetPeriodCustom,
      _ => period,
    };

class BudgetScreen extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onChanged;

  const BudgetScreen({super.key, this.embedded = false, this.onChanged});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final BudgetRepository _repository = BudgetRepository();
  final ChartZoomController _zoomController = ChartZoomController();
  List<BudgetRecord> _budgets = [];
  BudgetAnalytics? _analytics;
  int _monthsLookback = 6;
  bool _loading = true;
  String? _error;
  BudgetRecord? _pendingDelete;
  int _undoToken = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    if (_pendingDelete != null) {
      unawaited(_commitPendingDelete(_pendingDelete!, reload: false));
    }
    _zoomController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final now = DateTime.now();
      final rangeStart = DateTime(
        now.year,
        now.month - (_monthsLookback - 1),
        1,
      );
      final rangeEnd = DateTime(now.year, now.month + 1, 0);
      final results = await Future.wait([
        _repository.getBudgets(),
        _repository.getAnalytics(startDate: rangeStart, endDate: rangeEnd),
      ]);
      final items = results[0] as List<BudgetRecord>;
      final analytics = results[1] as BudgetAnalytics;
      if (!mounted) return;
      setState(() {
        _budgets = items;
        _analytics = analytics;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  String _money(double value) => '₹${value.toStringAsFixed(0)}';
  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Future<void> _openForm({BudgetRecord? budget}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _BudgetForm(budget: budget),
    );
    if (saved == true) {
      await _load();
      widget.onChanged?.call();
    }
  }

  Future<void> _commitPendingDelete(
    BudgetRecord item, {
    bool reload = true,
  }) async {
    try {
      await _repository.deleteBudget(item.id);
      if (reload && mounted) {
        await _load();
      }
      widget.onChanged?.call();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).budgetDeleteFailed('$e'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _delete(BudgetRecord item) async {
    final prev = _pendingDelete;
    if (prev != null && prev.id != item.id) {
      await _commitPendingDelete(prev, reload: false);
    }
    if (!mounted) return;
    setState(() {
      _pendingDelete = item;
      _undoToken++;
    });
  }

  void _undoPendingDelete() {
    if (_pendingDelete == null) return;
    setState(() => _pendingDelete = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = _loading
        ? const Padding(
            padding: EdgeInsets.all(20),
            child: FintechListLoadingSkeleton(),
          )
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppLocalizations.of(context).budgetLoadFailed(_error!),
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: widget.embedded
                  ? const EdgeInsets.only(bottom: 100)
                  : const EdgeInsets.fromLTRB(18, 12, 18, 100),
              children: [
                TutorialAnchor(
                  id: 'budgets.header',
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withValues(
                        alpha: 0.45,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)
                                    .planYourSpendingTitle,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppLocalizations.of(context).budgetDescription,
                              ),
                            ],
                          ),
                        ),
                        if (widget.embedded) ...[
                          const SizedBox(width: 12),
                          FilledButton.icon(
                            onPressed: () => _openForm(),
                            icon: const Icon(Icons.add),
                            label: Text(
                              AppLocalizations.of(context).addBudgetBtn,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                if (_analytics != null)
                  TutorialAnchor(
                    id: 'budgets.summary',
                    child: _analyticsSection(_analytics!),
                  ),
                const SizedBox(height: 18),
                TutorialAnchor(
                  id: 'budgets.list',
                  child: _budgets
                          .where((b) => _pendingDelete?.id != b.id)
                          .isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: LiquidGlassScope.of(context)
                                ? theme.colorScheme.surface.withValues(
                                    alpha: theme.brightness == Brightness.dark
                                        ? 0.22
                                        : 0.26,
                                  )
                                : theme.colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              BreathingAccentIcon(
                                icon: Icons.account_balance_wallet_outlined,
                                color: theme.colorScheme.primary,
                                size: 36,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                AppLocalizations.of(context).noBudgetsYet,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppLocalizations.of(context).budgetEmptyHint,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: _budgets.asMap().entries.map(
                            (e) => AnimatedDeletableItem(
                              isDeleted: _pendingDelete?.id == e.value.id,
                              child: AnimatedEntrance(
                                index: e.key,
                                child: _budgetCard(e.value),
                              ),
                            ),
                          ).toList(),
                        ),
                ),
              ],
            ),
          );

    final withUndoOverlay = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
            _undoPendingDelete,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoPendingDelete,
      },
      child: Stack(
        children: [
          body,
          if (_pendingDelete != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: Center(
                child: UndoDeleteBanner(
                  key: ValueKey('budget_undo_$_undoToken'),
                  duration: const Duration(seconds: 4),
                  message: AppLocalizations.of(context)
                      .budgetDeletedUndoMessage(_pendingDelete!.name),
                  accentColor: theme.colorScheme.primary,
                  onUndo: _undoPendingDelete,
                  onTimeout: () {
                    final item = _pendingDelete;
                    if (item != null) {
                      setState(() => _pendingDelete = null);
                      unawaited(_commitPendingDelete(item));
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.embedded) return withUndoOverlay;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).budgetLabel),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: AppLocalizations.of(context).budgetRefreshTooltip,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(AppLocalizations.of(context).addBudgetBtn),
      ),
      body: withUndoOverlay,
    );
  }

  Widget _analyticsSection(BudgetAnalytics data) {
    final theme = Theme.of(context);
    final months = _recentMonths(data.monthlyTotals, _monthsLookback);
    final categories = data.categoryTotals.entries.take(6).toList();
    final maxCategory = categories.fold<double>(
      0,
      (largest, item) => item.value > largest ? item.value : largest,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).budgetAnalyticsTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    AppLocalizations.of(context)
                        .budgetLookbackDescription(_monthsLookback),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 6,
                  label: Text(
                    AppLocalizations.of(context).budgetSixMonthsLabel,
                  ),
                ),
                ButtonSegment(
                  value: 12,
                  label: Text(AppLocalizations.of(context).budgetOneYearLabel),
                ),
              ],
              selected: {_monthsLookback},
              onSelectionChanged: (selection) {
                setState(() => _monthsLookback = selection.first);
                _zoomController.reset();
                _load();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).budgetTotalEligibleSpending,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                AnimatedMetricValue(
                  value: data.totalSpent,
                  builder: (context, v) => Text(
                    _money(v),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedChartReveal(
                  revealKey: '${_monthsLookback}_${data.totalSpent}',
                  builder: (context, progress) => InteractiveChartViewport(
                    controller: _zoomController,
                    itemCount: months.length,
                    minVisibleItems: math.min(2, months.length),
                    height: 195,
                    leftPlotInset: 48,
                    rightPlotInset: 10,
                    title: AppLocalizations.of(context)
                        .budgetMonthlySpendingTrend,
                    subtitle: AppLocalizations.of(context).budgetChartZoomHint,
                    tooltipBuilder: (context, window, visIdx, anchorX) {
                      final visible = months.sublist(
                        window.startIndex,
                        window.endIndex + 1,
                      );
                      final item = visible[visIdx];
                      return ChartFloatingTooltip(
                        title: item.label,
                        anchorFractionX: anchorX,
                        rows: [
                          (
                            label: AppLocalizations.of(context)
                                .budgetSpentLabel,
                            value: _money(item.value),
                            color: theme.colorScheme.primary,
                          ),
                        ],
                      );
                    },
                    builder: (context, window, hoveredVisIdx) {
                      final visible = months.sublist(
                        window.startIndex,
                        window.endIndex + 1,
                      );
                      return CustomPaint(
                        painter: _BudgetTrendPainter(
                          months: visible,
                          barColor: theme.colorScheme.primary,
                          gridColor: theme.dividerColor,
                          labelColor: theme.colorScheme.onSurfaceVariant,
                          selectedIndex: hoveredVisIdx,
                          revealProgress: progress,
                        ),
                        child: const SizedBox.expand(),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).budgetCategoryWiseSpending,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context)
                      .budgetTopCategories(categories.length),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                if (categories.isEmpty)
                  Text(AppLocalizations.of(context).budgetNoEligibleSpending)
                else
                  ...categories.map((entry) {
                    final ratio = maxCategory <= 0
                        ? 0.0
                        : (entry.value / maxCategory).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _budgetCategoryLabel(
                                    AppLocalizations.of(context),
                                    entry.key,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                _money(entry.value),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          AnimatedFractionBar(
                            fraction: ratio,
                            color: theme.colorScheme.primary,
                            trackColor:
                                theme.colorScheme.surfaceContainerHighest,
                            height: 9,
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppLocalizations.of(context).budgetAnalyticsExclusionNote,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  List<_MonthValue> _recentMonths(Map<String, double> totals, int count) {
    final now = DateTime.now();
    final l10n = AppLocalizations.of(context);
    final labels = [
      l10n.transactionMonthJan,
      l10n.transactionMonthFeb,
      l10n.transactionMonthMar,
      l10n.transactionMonthApr,
      l10n.transactionMonthMay,
      l10n.transactionMonthJun,
      l10n.transactionMonthJul,
      l10n.transactionMonthAug,
      l10n.transactionMonthSep,
      l10n.transactionMonthOct,
      l10n.transactionMonthNov,
      l10n.transactionMonthDec,
    ];
    return List.generate(count, (index) {
      final month = DateTime(now.year, now.month - (count - 1) + index, 1);
      final key =
          '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';
      final suffix = count > 6
          ? " '${(month.year % 100).toString().padLeft(2, '0')}"
          : '';
      return _MonthValue('${labels[month.month - 1]}$suffix', totals[key] ?? 0);
    });
  }

  Widget _budgetCard(BudgetRecord item) {
    final theme = Theme.of(context);
    final ratio = item.amount <= 0 ? 0.0 : item.spent / item.amount;
    final warning = ratio >= 1
        ? AppLocalizations.of(context).budgetExceededWarning
        : ratio >= 0.8
        ? AppLocalizations.of(context).budgetUsedWarning
        : null;
    final progressColor = ratio >= 1
        ? theme.colorScheme.error
        : ratio >= 0.8
        ? Colors.orange.shade700
        : theme.colorScheme.primary;
    return LimitWarningPulse(
      active: ratio >= 0.8,
      warningColor: progressColor,
      borderRadius: BorderRadius.circular(14),
      child: Card(
        margin: const EdgeInsets.only(bottom: 13),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${item.categoryName == null ? AppLocalizations.of(context).budgetOverallType : _budgetCategoryLabel(AppLocalizations.of(context), item.categoryName!)} • ${_date(item.startDate)} – ${_date(item.endDate)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) =>
                        v == 'edit' ? _openForm(budget: item) : _delete(item),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(
                          AppLocalizations.of(context).budgetEditLabel,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          AppLocalizations.of(context).budgetDeleteLabel,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context)
                        .budgetSpentAmount(_money(item.spent)),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    AppLocalizations.of(context)
                        .budgetLimitAmount(_money(item.amount)),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              AnimatedFractionBar(
                fraction: ratio.clamp(0.0, 1.0),
                color: progressColor,
                trackColor: theme.colorScheme.surfaceContainerHighest,
                height: 10,
              ),
              const SizedBox(height: 9),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.remaining >= 0
                        ? AppLocalizations.of(context)
                              .budgetRemainingAmount(_money(item.remaining))
                        : AppLocalizations.of(
                            context,
                          ).budgetOverLimitAmount(_money(item.remaining.abs())),
                    style: TextStyle(
                      color: item.remaining < 0
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text('${(ratio * 100).round()}%'),
                ],
              ),
              if (warning != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: progressColor,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        warning,
                        style: TextStyle(
                          color: progressColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetTrendPainter extends CustomPainter {
  final List<_MonthValue> months;
  final Color barColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;
  final double revealProgress;

  _BudgetTrendPainter({
    required this.months,
    required this.barColor,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (months.isEmpty) return;
    const left = 48.0;
    const top = 12.0;
    const bottom = 26.0;
    const right = 10.0;
    final w = math.max(1.0, size.width - left - right);
    final h = math.max(1.0, size.height - top - bottom);

    final bounds = ChartMath.safeBounds(
      months.map((m) => m.value),
      fallbackMin: 0,
      fallbackMax: 1000,
      includeZero: true,
    );
    final maxVal = math.max(1.0, bounds.max);
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final frac = i / 3;
      final y = top + h * (1 - frac);
      canvas.drawLine(Offset(left, y), Offset(left + w, y), gridPaint);
      _paintText(
        canvas,
        ChartMath.compactAmount(maxVal * frac),
        Offset(2, y - 6),
        labelColor,
      );
    }

    final slot = w / months.length;
    final barW = math.min(34.0, math.max(8.0, slot * 0.56));
    final ticks = ChartMath.pickTickIndices(months.length, maxTicks: 6).toSet();

    final prog = revealProgress.clamp(0.0, 1.0);
    var lastLabelRight = -1000.0;
    for (var i = 0; i < months.length; i++) {
      final item = months[i];
      final barProg = ChartMath.staggeredBarProgress(prog, i, months.length);
      final cx = left + slot * i + slot / 2;
      final bh = (item.value / maxVal).clamp(0.0, 1.0) * h * barProg;
      final selected = selectedIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barW / 2, top + h - bh, barW, math.max(2.0, bh)),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()..color = selected ? barColor : barColor.withValues(alpha: 0.78),
      );
      if (ticks.contains(i)) {
        lastLabelRight = ChartMath.paintCenteredXLabel(
          canvas,
          text: item.label,
          centerX: cx,
          y: top + h + 6,
          minLeft: left,
          maxRight: left + w,
          color: labelColor,
          lastRight: lastLabelRight,
          bold: selected,
        );
      }
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color, {
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _BudgetTrendPainter old) =>
      old.months != months ||
      old.selectedIndex != selectedIndex ||
      old.revealProgress != revealProgress;
}

class _MonthValue {
  final String label;
  final double value;
  const _MonthValue(this.label, this.value);
}

class _BudgetForm extends StatefulWidget {
  final BudgetRecord? budget;
  const _BudgetForm({this.budget});
  @override
  State<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<_BudgetForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _repository = BudgetRepository();
  static const _categories = [
    'Food',
    'Travel',
    'Personal',
    'Work',
    'Bills',
    'Shopping',
    'Health',
    'Education',
    'Other',
  ];
  String? _category;
  String _period = 'Monthly';
  DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _end = DateTime(DateTime.now().year, DateTime.now().month + 1, 0);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.budget;
    if (item != null) {
      _name.text = item.name;
      _amount.text = item.amount.toStringAsFixed(2);
      _category = item.categoryName;
      _start = item.startDate;
      _end = item.endDate;
      _period = 'Custom';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  void _setPeriod(String value) {
    final now = DateTime.now();
    setState(() {
      _period = value;
      if (value == 'Monthly') {
        _start = DateTime(now.year, now.month, 1);
        _end = DateTime(now.year, now.month + 1, 0);
      } else if (value == 'Weekly') {
        final today = _dateOnly(now);
        _start = today.subtract(Duration(days: today.weekday - 1));
        _end = _start.add(const Duration(days: 6));
      } else if (value == 'Yearly') {
        _start = DateTime(now.year, 1, 1);
        _end = DateTime(now.year, 12, 31);
      }
    });
  }

  Future<void> _pickDate(bool start) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = _dateOnly(picked);
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = _dateOnly(picked);
        if (_end.isBefore(_start)) _start = _end;
      }
      _period = 'Custom';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _repository.saveBudget(
        id: widget.budget?.id,
        name: _name.text.trim().isEmpty
            ? (_category == null
                  ? AppLocalizations.of(context).budgetOverallType
                  : AppLocalizations.of(context).budgetCategoryDefaultName(
                      _budgetCategoryLabel(
                        AppLocalizations.of(context),
                        _category!,
                      ),
                    ))
            : _name.text.trim(),
        amount: double.parse(_amount.text.trim()),
        startDate: _start,
        endDate: _end,
        categoryName: _category,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).budgetSaveFailed('$e')),
        ),
      );
    }
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.budget == null
                    ? AppLocalizations.of(context).budgetCreateTitle
                    : AppLocalizations.of(context).budgetEditTitle,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).budgetNameOptional,
                  hintText: AppLocalizations.of(context).budgetNameExample,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 13),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).budgetAmountLabel,
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  return n == null || n <= 0
                      ? AppLocalizations.of(context).budgetAmountValidation
                      : null;
                },
              ),
              const SizedBox(height: 13),
              DropdownButtonFormField<String?>(
                initialValue: _category,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).budgetTypeLabel,
                  border: OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(AppLocalizations.of(context).budgetOverallType),
                  ),
                  ..._categories.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c,
                      child: Text(
                        AppLocalizations.of(context).budgetCategoryOption(
                          _budgetCategoryLabel(AppLocalizations.of(context), c),
                        ),
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
              const SizedBox(height: 13),
              DropdownButtonFormField<String>(
                initialValue: _period,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).budgetPeriodLabel,
                  border: OutlineInputBorder(),
                ),
                items: const ['Weekly', 'Monthly', 'Yearly', 'Custom']
                    .map(
                      (p) => DropdownMenuItem(
                        value: p,
                        child: Text(
                          _budgetPeriodLabel(AppLocalizations.of(context), p),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) _setPeriod(v);
                },
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(true),
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        AppLocalizations.of(context)
                            .budgetStartDate(_date(_start)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(false),
                      icon: const Icon(Icons.event),
                      label: Text(
                        AppLocalizations.of(context).budgetEndDate(_date(_end)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context).budgetEmergencyExcludedNote,
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving
                        ? AppLocalizations.of(context).transactionSaving
                        : AppLocalizations.of(context).budgetSaveLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
