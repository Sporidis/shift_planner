import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_badge.dart';

/// The first column of a schedule row: who it is, and their hours this week
/// against their contract.
///
/// Fills the width its parent gives it; the timeline makes it 252 px.
class PersonCell extends StatelessWidget {
  const new({
    required this.name,
    required this.jobLabel,
    required this.scheduled,
    required this.contract,
    this.leadColor,
    this.isStudent = false,
    super.key,
  });

  /// Full name, e.g. "Tom Peeters". The avatar's initials come from it.
  final String name;

  /// What they do, e.g. "Sales" or "Baker".
  final String jobLabel;

  /// Hours scheduled this week.
  final double scheduled;

  /// Hours in their contract per week.
  final double contract;

  /// The color of the location this person leads: fills the avatar and
  /// gives them a Lead badge. `null` when they lead none.
  final LocationColor? leadColor;

  /// Shows a Student badge, unless they are a lead: one badge at most.
  final bool isStudent;

  bool get isOverContract => scheduled > contract;

  /// Lead wins over Student: leading a shop is what the manager plans by.
  PersonBadge? get _badge => switch (leadColor) {
    final color? => PersonBadge.lead(color: color),
    null when isStudent => const PersonBadge.student(),
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final text = theme.textTheme;
    const tabular = [FontFeature.tabularFigures()];
    final badge = _badge;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpace.s5, right: AppSpace.s3),
        child: Row(
          spacing: AppSpace.s2,
          children: [
            _Avatar(initials: initialsOf(name), color: leadColor),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                // Just enough air between name and job; less than the scale's
                // smallest step.
                spacing: 2,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Row(
                    spacing: AppSpace.s1,
                    children: [
                      Flexible(
                        child: Text(
                          jobLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(color: tokens.faint),
                        ),
                      ),
                      // Shrinks instead of overflowing when even the badge
                      // does not fit, e.g. with very large system text.
                      if (badge != null)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: badge,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              '${hoursLabel(scheduled)} / ${hoursLabel(contract)} h',
              style: isOverContract
                  ? text.bodySmall?.copyWith(
                      color: tokens.warnText,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabular,
                    )
                  : text.bodySmall?.copyWith(
                      color: tokens.faint,
                      fontFeatures: tabular,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The round initials: filled with the location color for a lead, quiet
/// for everyone else.
class _Avatar extends StatelessWidget {
  const new({required this.initials, required this.color});

  final String initials;
  final LocationColor? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = this.color;
    final fill = color == null
        ? scheme.surfaceContainerHighest
        : AppTokens.of(context).location(color).dot;

    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: color == null ? Border.all(color: scheme.outlineVariant) : null,
      ),
      child: Text(
        initials,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          // The location colors are mid-tones in both themes, so white
          // reads on every one of them; the quiet avatar uses normal text.
          color: color == null ? scheme.onSurface : Colors.white,
        ),
      ),
    );
  }
}

/// "TP" for "Tom Peeters": the first letter of the first two words that
/// start with a capital ("Jonas De Smet" → "JD").
String initialsOf(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty && word[0] == word[0].toUpperCase())
    .take(2)
    .map((word) => word[0])
    .join();

/// "38" for whole hours, "37.5" otherwise.
String hoursLabel(double hours) => hours == hours.roundToDouble()
    ? hours.toStringAsFixed(0)
    : hours.toStringAsFixed(1);
