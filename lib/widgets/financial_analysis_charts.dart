import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

typedef AnalysisTransactionData = ({
  DateTime date,
  double amount,
  bool isIncome,
  String category,
  bool isEmergency,
  bool isInvestment,
});

class FinancialAnalysisCharts extends StatefulWidget {
  final List<AnalysisTransactionData> transactions;
  final Color accentColor;
  final Color cardColor;
  final Color chartColor;
  final String currency;

  const FinancialAnalysisCharts({
    super.key,
    required this.transactions,
    required this.accentColor,
    required this.cardColor,
    required this.chartColor,
    this.currency = '₹',
  });

  @override
  State<FinancialAnalysisCharts> createState() =>
      _FinancialAnalysisChartsState();
}

class _FinancialAnalysisChartsState extends State<FinancialAnalysisCharts> {
  String _scope = 'Overall'; // 'Overall' or 'Monthly'
  int? _selectedBarMonth;
  int? _selectedLineMonth;
  int? _selectedPieSlice;
  int? _selectedHistogramBin;

  static const List<Color> _piePalette = [
    Color(0xFF2878B5),
    Color(0xFFF39C35),
    Color(0xFF159B70),
    Color(0xFF9254C8),
    Color(0xFFE16D55),
    Color(0xFF16A6A1),
    Color(0xFFD65DB1),
    Color(0xFF8A6D3B),
  ];

  List<AnalysisTransactionData> get _scopedTransactions {
    if (_scope == 'Overall') return widget.transactions;
    final now = DateTime.now();
    return widget.transactions
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .toList();
  }

  List<_MonthlyCashflow> get _monthlySeries {
    final map = <String, ({double income, double expense})>{};
    for (final t in widget.transactions) {
      if (t.isInvestment && t.isIncome) {
        // SELL proceeds are not ordinary income.
        continue;
      }
      final key =
          '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}';
      final prev = map[key] ?? (income: 0.0, expense: 0.0);
      map[key] = (
        income: prev.income + (t.isIncome ? t.amount : 0.0),
        expense: prev.expense + (!t.isIncome ? t.amount : 0.0),
      );
    }
    final keys = map.keys.toList()..sort();
    return keys
        .map(
          (k) => _MonthlyCashflow(
            month: k,
            income: map[k]!.income,
            expense: map[k]!.expense,
          ),
        )
        .toList();
  }

  List<_PieCategory> get _pieCategories {
    final totals = <String, double>{};
    for (final t in _scopedTransactions) {
      if (t.isIncome) continue;
      final label = t.isInvestment
          ? 'Investment • ${t.category}'
          : (t.isEmergency ? 'Emergency • ${t.category}' : t.category);
      totals.update(label, (v) => v + t.amount, ifAbsent: () => t.amount);
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (var i = 0; i < sorted.length; i++)
        _PieCategory(
          label: sorted[i].key,
          amount: sorted[i].value,
          color: _piePalette[i % _piePalette.length],
        ),
    ];
  }

  List<_HistogramBucket> get _histogramBuckets {
    final amounts = _scopedTransactions
        .where((t) => !t.isIncome && t.amount > 0)
        .map((t) => t.amount)
        .toList();
    if (amounts.isEmpty) return [];

    final minVal = amounts.reduce(math.min);
    final maxVal = amounts.reduce(math.max);
    const binCount = 6;
    if (maxVal <= minVal) {
      return [
        _HistogramBucket(low: minVal, high: maxVal, count: amounts.length),
      ];
    }
    final step = (maxVal - minVal) / binCount;
    final counts = List<int>.filled(binCount, 0);
    for (final val in amounts) {
      final idx = (((val - minVal) / (maxVal - minVal)) * binCount)
          .floor()
          .clamp(0, binCount - 1)
          .toInt();
      counts[idx]++;
    }
    return [
      for (var i = 0; i < binCount; i++)
        _HistogramBucket(
          low: minVal + step * i,
          high: minVal + step * (i + 1),
          count: counts[i],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthly = _monthlySeries;
    final pie = _pieCategories;
    final hist = _histogramBuckets;
    final totalPie = pie.fold<double>(0, (s, c) => s + c.amount);

    final cumulativeSavings = <double>[];
    var running = 0.0;
    for (final m in monthly) {
      running += m.net;
      cumulativeSavings.add(running);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Visual Analytics',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Monthly', label: Text('Monthly')),
                ButtonSegment(value: 'Overall', label: Text('Overall')),
              ],
              selected: {_scope},
              onSelectionChanged: (v) => setState(() {
                _scope = v.first;
                _selectedPieSlice = null;
                _selectedHistogramBin = null;
              }),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 1. Bar Graph: Monthly Income vs Expenses
        _chartCard(
          context,
          title: 'Bar Graph • Monthly Income vs Expenses',
          subtitle: 'Green = Income • Orange = Expenses (including Investment BUY)',
          child: monthly.isEmpty
              ? const _EmptyChartNote('Add transactions to render the bar graph.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 170,
                      width: double.infinity,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          int idxAt(Offset pos) => (monthly.isEmpty ||
                                  constraints.maxWidth <= 0)
                              ? 0
                              : ((pos.dx / constraints.maxWidth)
                                            .clamp(0.0, 0.9999) *
                                        monthly.length)
                                    .floor();
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onHover: (e) => setState(
                              () => _selectedBarMonth = idxAt(e.localPosition),
                            ),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (e) => setState(
                                () => _selectedBarMonth = idxAt(e.localPosition),
                              ),
                              child: CustomPaint(
                                painter: _GroupedBarPainter(
                                  series: monthly,
                                  gridColor: theme.dividerColor,
                                  labelColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  selectedIndex: _selectedBarMonth,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      () {
                        final idx = (_selectedBarMonth != null &&
                                _selectedBarMonth! < monthly.length)
                            ? _selectedBarMonth!
                            : monthly.length - 1;
                        final m = monthly[idx];
                        return '${m.month}  •  Income: ${widget.currency}${m.income.toStringAsFixed(0)}  •  Expenses: ${widget.currency}${m.expense.toStringAsFixed(0)}  •  Net: ${m.net >= 0 ? '+' : '-'}${widget.currency}${m.net.abs().toStringAsFixed(0)}';
                      }(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 14),

        // 2. Line Graph: Cumulative & Monthly Net Savings
        _chartCard(
          context,
          title: 'Line Graph • Overall Savings Trend',
          subtitle: 'Cumulative net savings progression across months',
          child: monthly.isEmpty
              ? const _EmptyChartNote('Add transactions to render the line graph.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 165,
                      width: double.infinity,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          int idxAt(Offset pos) => (cumulativeSavings.length <= 1 ||
                                  constraints.maxWidth <= 0)
                              ? 0
                              : ((pos.dx / constraints.maxWidth)
                                            .clamp(0.0, 1.0) *
                                        (cumulativeSavings.length - 1))
                                    .round();
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onHover: (e) => setState(
                              () => _selectedLineMonth = idxAt(e.localPosition),
                            ),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (e) => setState(
                                () => _selectedLineMonth = idxAt(e.localPosition),
                              ),
                              child: CustomPaint(
                                painter: _SavingsLinePainter(
                                  values: cumulativeSavings,
                                  lineColor: widget.chartColor,
                                  gridColor: theme.dividerColor,
                                  labelColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  selectedIndex: _selectedLineMonth,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      () {
                        final idx = (_selectedLineMonth != null &&
                                _selectedLineMonth! < monthly.length)
                            ? _selectedLineMonth!
                            : monthly.length - 1;
                        final cum = cumulativeSavings[idx];
                        final monthNet = monthly[idx].net;
                        return '${monthly[idx].month}  •  Month Net: ${monthNet >= 0 ? '+' : '-'}${widget.currency}${monthNet.abs().toStringAsFixed(0)}  •  Cumulative Overall Savings: ${cum >= 0 ? '+' : '-'}${widget.currency}${cum.abs().toStringAsFixed(0)}';
                      }(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 14),

        // 3. Pie / Donut Chart: Expense Category Share
        _chartCard(
          context,
          title: 'Pie Chart • Expense Distribution ($_scope)',
          subtitle: 'Share of each expense, investment BUY, and emergency category',
          child: pie.isEmpty
              ? const _EmptyChartNote('No expenses recorded in this period.')
              : Column(
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 170,
                          height: 170,
                          child: CustomPaint(
                            painter: _PieChartPainter(
                              slices: pie,
                              total: totalPie,
                              selectedIndex: _selectedPieSlice,
                              centerColor: widget.cardColor,
                              textColor: theme.colorScheme.onSurface,
                              currency: widget.currency,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < math.min(pie.length, 7); i++)
                                InkWell(
                                  onTap: () => setState(
                                    () => _selectedPieSlice =
                                        _selectedPieSlice == i ? null : i,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 3,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: pie[i].color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Expanded(
                                          child: Text(
                                            pie[i].label,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight:
                                                  _selectedPieSlice == i
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${(pie[i].amount / totalPie * 100).toStringAsFixed(1)}%',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 14),

        // 4. Histogram: Transaction Amount Distribution
        _chartCard(
          context,
          title: 'Histogram • Spend Size Distribution ($_scope)',
          subtitle: 'Number of outgoing transactions per rupee amount range',
          child: hist.isEmpty
              ? const _EmptyChartNote('No expense transactions for histogram.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 145,
                      width: double.infinity,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          int idxAt(Offset pos) => (hist.isEmpty ||
                                  constraints.maxWidth <= 0)
                              ? 0
                              : ((pos.dx / constraints.maxWidth)
                                            .clamp(0.0, 0.9999) *
                                        hist.length)
                                    .floor();
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onHover: (e) => setState(
                              () => _selectedHistogramBin = idxAt(
                                e.localPosition,
                              ),
                            ),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (e) => setState(
                                () => _selectedHistogramBin = idxAt(
                                  e.localPosition,
                                ),
                              ),
                              child: CustomPaint(
                                painter: _HistogramPainter(
                                  buckets: hist,
                                  barColor: widget.chartColor,
                                  gridColor: theme.dividerColor,
                                  selectedIndex: _selectedHistogramBin,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      () {
                        final idx = (_selectedHistogramBin != null &&
                                _selectedHistogramBin! < hist.length)
                            ? _selectedHistogramBin!
                            : 0;
                        final b = hist[idx];
                        return 'Band ${idx + 1}: ${widget.currency}${b.low.toStringAsFixed(0)} – ${widget.currency}${b.high.toStringAsFixed(0)}  •  ${b.count} transaction${b.count == 1 ? '' : 's'}';
                      }(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _chartCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: widget.cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: widget.accentColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _EmptyChartNote extends StatelessWidget {
  final String text;
  const _EmptyChartNote(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

class _MonthlyCashflow {
  final String month;
  final double income;
  final double expense;
  const _MonthlyCashflow({
    required this.month,
    required this.income,
    required this.expense,
  });
  double get net => income - expense;
}

class _PieCategory {
  final String label;
  final double amount;
  final Color color;
  const _PieCategory({
    required this.label,
    required this.amount,
    required this.color,
  });
}

class _HistogramBucket {
  final double low;
  final double high;
  final int count;
  const _HistogramBucket({
    required this.low,
    required this.high,
    required this.count,
  });
}

class _GroupedBarPainter extends CustomPainter {
  final List<_MonthlyCashflow> series;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  const _GroupedBarPainter({
    required this.series,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;
    const bottomPad = 18.0;
    final rect = Rect.fromLTWH(0, 6, size.width, size.height - bottomPad - 6);

    for (var i = 0; i <= 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()..color = gridColor.withValues(alpha: 0.6),
      );
    }

    var maxVal = 0.0;
    for (final m in series) {
      maxVal = math.max(maxVal, math.max(m.income, m.expense));
    }
    if (maxVal <= 0) maxVal = 1.0;

    final slot = rect.width / series.length;
    final barW = math.max(4.0, math.min(20.0, slot * 0.34));

    for (var i = 0; i < series.length; i++) {
      final m = series[i];
      final cx = rect.left + slot * i + slot / 2;
      final incH = (m.income / maxVal) * rect.height;
      final expH = (m.expense / maxVal) * rect.height;
      final isSel = selectedIndex == i;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW - 1, rect.bottom - incH, barW, incH),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFF159B70).withValues(alpha: isSel ? 1.0 : 0.8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 1, rect.bottom - expH, barW, expH),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFFE16D55).withValues(alpha: isSel ? 1.0 : 0.8),
      );

      if (i == 0 || i == series.length - 1 || i == series.length ~/ 2 || isSel) {
        final tp = TextPainter(
          text: TextSpan(
            text: m.month.substring(2),
            style: TextStyle(fontSize: 9.5, color: labelColor),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset((cx - tp.width / 2).clamp(0, size.width - tp.width), size.height - 14));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GroupedBarPainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _SavingsLinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  const _SavingsLinePainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const pad = 12.0;
    final rect = Rect.fromLTWH(pad, pad, size.width - pad * 2, size.height - pad * 2);
    final minV = math.min(0.0, values.reduce(math.min));
    final maxV = math.max(0.0, values.reduce(math.max));
    final span = maxV == minV ? 1.0 : maxV - minV;

    double yFor(double v) => rect.bottom - ((v - minV) / span) * rect.height;

    final zeroY = yFor(0);
    canvas.drawLine(
      Offset(rect.left, zeroY),
      Offset(rect.right, zeroY),
      Paint()
        ..color = gridColor
        ..strokeWidth = 1.2,
    );

    Offset at(int i) => Offset(
      rect.left +
          (values.length == 1 ? rect.width / 2 : rect.width * i / (values.length - 1)),
      yFor(values[i]),
    );

    if (values.length > 1) {
      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (var i = 1; i < values.length; i++) {
        path.lineTo(at(i).dx, at(i).dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round,
      );
    }

    for (var i = 0; i < values.length; i++) {
      final pt = at(i);
      final isSel = selectedIndex == i;
      canvas.drawCircle(
        pt,
        isSel ? 5.5 : 3.5,
        Paint()
          ..color = values[i] >= 0
              ? const Color(0xFF159B70)
              : const Color(0xFFE16D55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SavingsLinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.lineColor != lineColor;
}

class _PieChartPainter extends CustomPainter {
  final List<_PieCategory> slices;
  final double total;
  final int? selectedIndex;
  final Color centerColor;
  final Color textColor;
  final String currency;

  const _PieChartPainter({
    required this.slices,
    required this.total,
    required this.selectedIndex,
    required this.centerColor,
    required this.textColor,
    required this.currency,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (slices.isEmpty || total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    var startAngle = -math.pi / 2;

    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * 2 * math.pi;
      final isSel = selectedIndex == i;
      final r = isSel ? radius + 5 : radius;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        startAngle,
        sweep,
        true,
        Paint()..color = slices[i].color,
      );
      startAngle += sweep;
    }

    // Donut hole for clean readability
    canvas.drawCircle(center, radius * 0.54, Paint()..color = centerColor);

    final focusText = (selectedIndex != null && selectedIndex! < slices.length)
        ? '$currency${slices[selectedIndex!].amount.toStringAsFixed(0)}'
        : '$currency${total.toStringAsFixed(0)}';
    final tp = TextPainter(
      text: TextSpan(
        text: focusText,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) =>
      oldDelegate.slices != slices ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.centerColor != centerColor;
}

class _HistogramPainter extends CustomPainter {
  final List<_HistogramBucket> buckets;
  final Color barColor;
  final Color gridColor;
  final int? selectedIndex;

  const _HistogramPainter({
    required this.buckets,
    required this.barColor,
    required this.gridColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()..color = gridColor);
    }
    final maxCount = buckets.map((b) => b.count).reduce(math.max);
    final safeMax = maxCount == 0 ? 1 : maxCount;
    final slot = size.width / buckets.length;

    for (var i = 0; i < buckets.length; i++) {
      final h = (buckets[i].count / safeMax) * (size.height - 12);
      final rect = Rect.fromLTWH(
        i * slot + slot * 0.12,
        size.height - h,
        math.max(4.0, slot * 0.76),
        h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()..color = barColor.withValues(alpha: selectedIndex == i ? 1.0 : 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HistogramPainter oldDelegate) =>
      oldDelegate.buckets != buckets ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.barColor != barColor;
}
