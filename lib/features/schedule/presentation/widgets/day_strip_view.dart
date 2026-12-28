import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/schedule/presentation/day_strip.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/hour_lines.dart';

/// Width of the names in front of each line.
const double _nameWidth = 56;

/// Height of one bar, and of one line of bars with its margin.
const double _barHeight = 18;
const double _laneHeight = 22;

/// The draft's day at its location: the person's own shifts and the new one,
/// then everyone else working there, and when it is open.
///
/// Fills the width its parent gives it.
class DayStripView extends StatelessWidget {
  const new({required this.strip, super.key});

  final DayStrip strip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final title =
        '${DateFormat('EEEE d MMMM').format(strip.day)} · '
        '${strip.locationName}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s1,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        const _HourTicks(),
        for (final row in strip.rows) _Row(row),
        if (strip.isAlone)
          Padding(
            padding: const EdgeInsets.only(left: _nameWidth + AppSpace.s2),
            child: Text(
              'Nobody else works here that day.',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        const Divider(height: AppSpace.s3),
        _OpeningHours(strip.openingHours),
      ],
    );
  }
}

/// A name, then the line with its bars.
class _Line extends StatelessWidget {
  const new({required this.label, required this.child, this.labelStyle});

  final String label;
  final TextStyle? labelStyle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpace.s2,
      children: [
        SizedBox(
          width: _nameWidth,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle ?? Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// "06 12 18" above the lines.
class _HourTicks extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    return ExcludeSemantics(
      child: _Line(
        label: '',
        child: SizedBox(
          height: 14,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (final hour in TimelineAxis.tickHours)
                  Positioned(
                    left:
                        constraints.maxWidth *
                            TimelineAxis.fraction(Duration(hours: hour)) -
                        8,
                    width: 16,
                    child: Text(
                      hour.toString().padLeft(2, '0'),
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One person's line: their shifts as bars on the day's axis.
class _Row extends StatelessWidget {
  const new(this.row);

  final StripRow row;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.bodySmall;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.medium;

    return Semantics(
      label: row.semanticLabel,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: row.isDraftPerson ? scheme.surfaceContainerHighest : null,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s1,
            vertical: 2,
          ),
          child: _Line(
            label: row.name,
            labelStyle: row.isDraftPerson
                ? text?.copyWith(fontWeight: FontWeight.w600)
                : text?.copyWith(color: scheme.onSurfaceVariant),
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.curve,
              height: row.lanes * _laneHeight + 4,
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: HourLines(scheme.outlineVariant),
                      ),
                    ),
                    for (final bar in row.bars)
                      _placed(bar, constraints.maxWidth, duration),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _placed(StripBar bar, double width, Duration duration) {
    final span = TimelineAxis.spanOf(
      DateTime(bar.start.year, bar.start.month, bar.start.day),
      bar.start,
      bar.end,
    );
    return AnimatedPositioned(
      duration: duration,
      curve: AppMotion.curve,
      left: span.start * width,
      width: (span.end - span.start) * width - 2,
      top: 2 + bar.lane * _laneHeight,
      height: _barHeight,
      child: _Bar(bar),
    );
  }
}

/// A shift: filled for one already planned, outlined for the new one, red
/// where they clash.
class _Bar extends StatelessWidget {
  const new(this.bar);

  final StripBar bar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chip = AppTokens.of(context).location(bar.color);

    final (fill, border, textColor) = switch (bar.kind) {
      StripBarKind.existing => (
        chip.background,
        BorderSide(color: chip.dot.withValues(alpha: 0.35)),
        chip.foreground,
      ),
      StripBarKind.conflicting => (
        scheme.error.withValues(alpha: 0.12),
        BorderSide(color: scheme.error, width: 1.5),
        scheme.error,
      ),
      StripBarKind.draft => (
        chip.dot.withValues(alpha: 0.12),
        BorderSide(color: chip.dot, width: 1.5),
        chip.foreground,
      ),
      StripBarKind.blockedDraft => (
        scheme.error.withValues(alpha: 0.08),
        BorderSide(color: scheme.error, width: 1.5),
        scheme.error,
      ),
    };

    final label = [
      '${shortClockTime(bar.start)}-${shortClockTime(bar.end)}',
      ?bar.otherLocationName,
      if (bar.isDraft) 'new',
    ].join(' · ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        border: Border.fromBorderSide(border),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// When the location is open that day, as a grey bar, or "Closed".
class _OpeningHours extends StatelessWidget {
  const new(this.openingHours);

  final ({Duration opensAt, Duration closesAt})? openingHours;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hours = openingHours;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: scheme.onSurfaceVariant);

    return Semantics(
      label: hours == null
          ? 'Closed that day'
          : 'Open from ${clockTimeOf(hours.opensAt)} '
                'to ${clockTimeOf(hours.closesAt)}',
      excludeSemantics: true,
      child: _Line(
        label: hours == null ? 'Closed' : 'Open',
        labelStyle: style,
        child: SizedBox(
          height: 8,
          child: hours == null
              ? null
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final from = TimelineAxis.fraction(hours.opensAt);
                    final until = TimelineAxis.fraction(hours.closesAt);
                    return Stack(
                      children: [
                        Positioned(
                          left: from * constraints.maxWidth,
                          width: (until - from) * constraints.maxWidth,
                          top: 0,
                          bottom: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.outlineVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}
