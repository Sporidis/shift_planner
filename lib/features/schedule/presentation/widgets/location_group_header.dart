import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';

/// The band above a home location's people in the schedule, e.g.
/// "● Gent  4 people · lead: Tom".
///
/// Fills the width its parent gives it. The line under it comes from the
/// list, like the lines between rows.
class LocationGroupHeader extends StatelessWidget {
  const new({
    required this.name,
    required this.color,
    required this.peopleCount,
    this.leadName,
    super.key,
  });

  final String name;
  final LocationColor color;
  final int peopleCount;

  /// First name of the location's lead. `null` for the bakehouse, or a
  /// shop without one.
  final String? leadName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final label = Theme.of(context).textTheme.labelMedium;
    final meta = [
      '$peopleCount ${peopleCount == 1 ? 'person' : 'people'}',
      if (leadName != null) 'lead: $leadName',
    ].join(' · ');

    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 30),
        child: Padding(
          // Same left edge as PersonCell, so the dot sits above the avatars.
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5),
          child: Row(
            spacing: AppSpace.s2,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: tokens.location(color).dot,
                  shape: BoxShape.circle,
                ),
              ),
              // The name starts a new group: screen readers can jump to it.
              Semantics(
                header: true,
                child: Text(
                  name,
                  style: label?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Flexible(
                child: Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: label?.copyWith(color: tokens.faint),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
