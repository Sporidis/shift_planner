import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';

/// Whether a shop has sales staff on a day.
enum Coverage { covered, gap, closed }

/// One shop's coverage on one day.
typedef ShopCoverage = ({String name, LocationColor color, Coverage coverage});

/// The short note next to the dots: "1 gap", "2 closed" or "Shops closed".
/// Empty when every open shop is covered.
String coverageNote(List<ShopCoverage> shops) {
  if (_allClosed(shops)) return 'Shops closed';

  final gaps = shops.where((shop) => shop.coverage == Coverage.gap).length;
  if (gaps > 0) return '$gaps ${gaps == 1 ? 'gap' : 'gaps'}';

  final closed = shops.where((shop) => shop.coverage == Coverage.closed);
  return closed.isEmpty ? '' : '${closed.length} closed';
}

/// What the tooltip and a screen reader say about the day's coverage.
String coverageDescription(List<ShopCoverage> shops) {
  if (_allClosed(shops)) return 'Shops closed';

  final gaps = [
    for (final shop in shops)
      if (shop.coverage == Coverage.gap) shop.name,
  ];
  return gaps.isEmpty
      ? 'Every open shop is covered'
      : 'No sales staff in ${gaps.join(', ')}';
}

bool _allClosed(List<ShopCoverage> shops) =>
    shops.isNotEmpty && shops.every((shop) => shop.coverage == Coverage.closed);

/// The top of one day's column: the date, a dot per shop for its coverage,
/// and the hour ticks of the timeline below it.
///
/// Fills the width its parent gives it; the line beside it comes from the
/// grid.
class DayHeader extends StatelessWidget {
  const new({required this.date, this.coverage = const [], super.key});

  final DateTime date;

  /// One entry per shop, in the order the dots should appear.
  final List<ShopCoverage> coverage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final text = Theme.of(context).textTheme;
    final note = coverageNote(coverage);
    final hasGap = coverage.any((shop) => shop.coverage == Coverage.gap);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s2,
        AppSpace.s2,
        AppSpace.s2,
        AppSpace.s1,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s1,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: AppSpace.s1,
            children: [
              Text(
                DateFormat.E().format(date),
                style: text.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${date.day}',
                style: text.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Tooltip(
            message: coverageDescription(coverage),
            child: Semantics(
              label: coverageDescription(coverage),
              excludeSemantics: true,
              child: Row(
                spacing: AppSpace.s1,
                children: [
                  if (!_allClosed(coverage))
                    for (final shop in coverage) _CoverageDot(shop),
                  // Always there, even when the note is empty: one line of
                  // text keeps every header the same height, dots or not.
                  Flexible(
                    child: Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(
                        color: hasGap ? tokens.warnText : tokens.faint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Decoration for the eye only: the hours are on every bar too.
          const ExcludeSemantics(child: _HourTicks()),
        ],
      ),
    );
  }
}

/// A filled dot, a warn ring or a dash, for one shop.
class _CoverageDot extends StatelessWidget {
  const new(this.shop);

  final ShopCoverage shop;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);

    return switch (shop.coverage) {
      Coverage.covered => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: tokens.location(shop.color).dot,
          shape: BoxShape.circle,
        ),
      ),
      Coverage.gap => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: tokens.warn, width: 1.5),
        ),
      ),
      Coverage.closed => Container(
        width: 6,
        height: 2,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.outline,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    };
  }
}

/// "06 12 18", each centred on its hour of the timeline below.
class _HourTicks extends StatelessWidget {
  const new();

  static const _hours = [6, 12, 18];

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontSize: 10,
      color: AppTokens.of(context).faint,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          // Not shown: gives the stack the height of one line of text.
          Text(' ', style: style),
          for (final hour in _hours)
            Positioned(
              left:
                  constraints.maxWidth *
                  TimelineAxis.fraction(Duration(hours: hour)),
              child: FractionalTranslation(
                translation: const Offset(-0.5, 0),
                child: Text(hour.toString().padLeft(2, '0'), style: style),
              ),
            ),
        ],
      ),
    );
  }
}
