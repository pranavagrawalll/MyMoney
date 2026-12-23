import 'package:material_ui/material_ui.dart';

/// Universal time unit selector used across Loan Calculators, Reminders,
/// Analysis ranges, and Investment / Export filters.
enum TimeUnit {
  days('Days', 'Day', 'd', 365.0),
  weeks('Weeks', 'Week', 'w', 52.0),
  months('Months', 'Month', 'mo', 12.0),
  years('Years', 'Year', 'yr', 1.0);

  final String label;
  final String singularLabel;
  final String shortLabel;
  final double periodsPerYear;

  const TimeUnit(
    this.label,
    this.singularLabel,
    this.shortLabel,
    this.periodsPerYear,
  );

  /// Converts [value] in this unit into years.
  double toYears(double value) => value / periodsPerYear;

  /// Converts [value] in this unit into months (fractional).
  double toMonths(double value) => toYears(value) * 12.0;

  /// Converts [value] in this unit into approximate calendar days.
  double toDays(double value) => switch (this) {
    TimeUnit.days => value,
    TimeUnit.weeks => value * 7.0,
    TimeUnit.months => value * (365.0 / 12.0),
    TimeUnit.years => value * 365.0,
  };

  /// Converts [value] in this unit into rounded positive whole months.
  int toWholeMonths(num value) {
    if (value <= 0) return 0;
    return toMonths(value.toDouble()).round().clamp(1, 1200);
  }

  /// Converts [value] from this unit to [target].
  double convert(double value, {required TimeUnit target}) {
    if (this == target) return value;
    return toYears(value) * target.periodsPerYear;
  }

  /// Formats a human-readable duration like `"36 Months"` or `"1 Year"`.
  String format(num value) => '$value ${value == 1 ? singularLabel : label}';
}

/// Compact reusable dropdown for selecting `Days`, `Weeks`, `Months`, or `Years`.
class TimeUnitDropdown extends StatelessWidget {
  final TimeUnit value;
  final ValueChanged<TimeUnit> onChanged;
  final String labelText;
  final String Function(TimeUnit unit)? unitLabelBuilder;

  const TimeUnitDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.labelText = 'Unit',
    this.unitLabelBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<TimeUnit>(
      initialValue: value,
      isDense: true,
      decoration: InputDecoration(
        labelText: labelText,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 12,
        ),
      ),
      items: TimeUnit.values
          .map(
            (unit) => DropdownMenuItem<TimeUnit>(
              value: unit,
              child: Text(
                unitLabelBuilder?.call(unit) ?? unit.label,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }
}
