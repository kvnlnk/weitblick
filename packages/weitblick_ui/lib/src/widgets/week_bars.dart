import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';
import 'package:weitblick_ui/src/tokens.g.dart';

/// Seven bars for the last seven days, today in `pine`, the others in `pine-soft`.
///
/// Weekday abbreviations are shown below the bars; they come from the app (ARB / intl).
class WeekBars extends StatelessWidget {
  /// Creates the chart. [values] and [dayLabels] must have seven entries each.
  const new({
    required this.values,
    required this.dayLabels,
    super.key,
    this.todayIndex = 6,
    this.barAreaHeight = 96,
    this.semanticsLabelBuilder,
  }) : assert(todayIndex >= 0 && todayIndex < 7, 'todayIndex must be 0..6');

  /// One value per day, oldest first (e.g. breaks done).
  final List<int> values;

  /// One short weekday label per day, e.g. "Mo".
  final List<String> dayLabels;

  /// Index of today in [values]; highlighted in `pine`.
  final int todayIndex;

  /// Height of the tallest bar in logical pixels.
  final double barAreaHeight;

  /// Screen reader text of one bar; defaults to "`dayLabel`: `value`".
  final String Function(String dayLabel, int value)? semanticsLabelBuilder;

  /// Height of a bar for a day without value, so the day stays visible.
  static const double emptyBarHeight = 4;

  @override
  Widget build(BuildContext context) {
    assert(values.length == 7, 'WeekBars needs seven values');
    assert(dayLabels.length == 7, 'WeekBars needs seven day labels');
    final c = context.weitblickColors;
    final maxValue = values.fold<int>(0, math.max);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: WeitblickSpacing.space2),
          Expanded(
            child: Semantics(
              label:
                  semanticsLabelBuilder?.call(dayLabels[i], values[i]) ??
                  '${dayLabels[i]}: ${values[i]}',
              selected: i == todayIndex,
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: barAreaHeight,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: maxValue == 0
                            ? emptyBarHeight
                            : math.max(emptyBarHeight, barAreaHeight * values[i] / maxValue),
                        decoration: BoxDecoration(
                          color: i == todayIndex ? c.pine : c.pineSoft,
                          borderRadius: BorderRadius.circular(WeitblickRadii.sm),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: WeitblickSpacing.space2),
                  Text(
                    dayLabels[i],
                    style: WeitblickTextStyles.label.copyWith(
                      color: i == todayIndex ? c.ink : c.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
