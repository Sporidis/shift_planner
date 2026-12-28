import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';

/// When the shift starts and ends: a slider with two handles along the
/// same 03:00-22:00 day as the timeline and the day strip, in half hours.
class ShiftTimePicker extends StatelessWidget {
  const new({
    required this.start,
    required this.end,
    required this.length,
    required this.onChanged,
    super.key,
  });

  /// The smallest move of a handle.
  static const step = Duration(minutes: 30);

  /// The ends of the slider: the timeline's day.
  static const Duration earliest = TimelineAxis.start;
  static Duration get latest => TimelineAxis.start + TimelineAxis.length;

  /// Times of day.
  final Duration start;
  final Duration end;

  /// How long the shift is, shown next to the times.
  final Duration length;

  final void Function(Duration start, Duration end) onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final small = text.bodySmall?.copyWith(color: muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpace.s2,
          children: [
            Expanded(child: Text('Time', style: small)),
            Text(
              '${clockTimeOf(start)} – ${clockTimeOf(end)}',
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text('${hoursLabel(length.inMinutes / 60)} h', style: small),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            // 38 half hours would be a row of dots: steps without marks.
            tickMarkShape: SliderTickMarkShape.noTickMark,
            rangeTickMarkShape: const RoundRangeSliderTickMarkShape(
              tickMarkRadius: 0,
            ),
            showValueIndicator: ShowValueIndicator.onDrag,
          ),
          child: RangeSlider(
            values: _sliderValues,
            min: earliest.inMinutes.toDouble(),
            max: latest.inMinutes.toDouble(),
            divisions: (latest - earliest).inMinutes ~/ step.inMinutes,
            labels: RangeLabels(clockTimeOf(start), clockTimeOf(end)),
            semanticFormatterCallback: (minutes) =>
                clockTimeOf(Duration(minutes: minutes.round())),
            onChanged: _onSliderChanged,
          ),
        ),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(clockTimeOf(earliest), style: small),
              Text(clockTimeOf(latest), style: small),
            ],
          ),
        ),
      ],
    );
  }

  /// Where the handles go, kept on the slider. An end that runs into the
  /// next day (a night shift) sits at the slider's end.
  RangeValues get _sliderValues {
    double onSlider(Duration time) =>
        time.inMinutes.clamp(earliest.inMinutes, latest.inMinutes).toDouble();
    final startValue = onSlider(start);
    final endValue = end > start ? onSlider(end) : onSlider(latest);
    return RangeValues(
      startValue,
      endValue < startValue ? startValue : endValue,
    );
  }

  /// Gives the new times back, but never lets the handles meet: a shift
  /// lasts at least one step.
  void _onSliderChanged(RangeValues values) {
    final newStart = Duration(minutes: values.start.round());
    final newEnd = Duration(minutes: values.end.round());
    if (newEnd - newStart < step) return;
    onChanged(newStart, newEnd);
  }
}
