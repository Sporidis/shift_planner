import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';

/// A small label next to a person's name: Lead, in the color of the shop
/// they lead, or Student.
class PersonBadge extends StatelessWidget {
  const new lead({required LocationColor this.color, super.key});
  const new student({super.key}) : color = null;

  /// The color of the location this person leads; `null` for a student.
  final LocationColor? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    final scheme = Theme.of(context).colorScheme;

    final Color? background;
    final Color foreground;
    final Color border;
    if (color == null) {
      // Student: no fill, so it stays quieter than a Lead badge.
      background = null;
      foreground = scheme.onSurfaceVariant;
      border = scheme.outline;
    } else {
      final chip = AppTokens.of(context).location(color);
      background = chip.background;
      foreground = chip.foreground;
      border = chip.dot.withValues(alpha: 0.4);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: border),
      ),
      child: Text(
        color == null ? 'Student' : 'Lead',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          height: 1.4,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
