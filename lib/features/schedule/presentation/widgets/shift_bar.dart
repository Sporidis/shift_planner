import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/core/widgets/press_feedback.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/flash_highlight.dart';

class ShiftBar extends StatelessWidget {
  const new({
    required this.start,
    required this.end,
    required this.color,
    required this.locationName,
    this.warnings = const [],
    this.semanticLabel,
    this.onTap,
    this.flashKey,
    this.flashColor,
    super.key,
  });

  final DateTime start;
  final DateTime end;

  /// The color of the location the shift is in.
  final LocationColor color;
  final String locationName;

  /// Rule messages for this shift. Any warning gives the bar a warn border.
  final List<String> warnings;

  /// What. a screen reader says. The bar does not know whose shift it is or
  /// on which day; the row that places it does, so it can pass a fuller one.
  final String? semanticLabel;

  final VoidCallback? onTap;

  /// Set to point the bar out: it scrolls into view and flashes. A new key
  /// flashes it again.
  final Key? flashKey;

  /// The color of that flash.
  final Color? flashColor;

  @override
  Widget build(BuildContext context) {
    final bar = _buildBar(context);
    return switch (flashKey) {
      final flashKey? => FlashHighlight(
        key: flashKey,
        color: flashColor,
        child: bar,
      ),
      null => bar,
    };
  }

  Widget _buildBar(BuildContext context) {
    final tokens = AppTokens.of(context);
    final chip = tokens.location(color);
    final hasWarning = warnings.isNotEmpty;
    final times = '${clockTime(start)}-${clockTime(end)}';

    return Semantics(
      label:
          semanticLabel ??
          [
            '$locationName, ${clockTime(start)} to ${clockTime(end)}',
            if (hasWarning) 'Warning: ${warnings.join(' ')}',
          ].join('. '),
      button: onTap != null,
      excludeSemantics: true,
      child: Tooltip(
        // Each warning is a sentence of its own: one per line.
        message: ['$locationName. $times', ...warnings].join('\n'),
        child: PressFeedback(
          enabled: onTap != null,
          child: Material(
            color: chip.background,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              side: hasWarning
                  ? BorderSide(color: tokens.warn, width: 1.5)
                  : BorderSide(color: chip.dot.withValues(alpha: 0.5)),
            ),
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          // Not only the orange border: color alone is easy
                          // to miss, and some can't tell it apart.
                          if (hasWarning)
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 12,
                              color: tokens.warn,
                            ),
                          Text(
                            '${shortClockTime(start)}-${shortClockTime(end)}',
                            maxLines: 1,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: chip.foreground,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
