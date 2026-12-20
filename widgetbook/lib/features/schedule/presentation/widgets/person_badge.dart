import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_badge.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(name: 'All badges', type: PersonBadge)
Widget buildPersonBadgeAll(BuildContext context) {
  return Wrap(
    spacing: AppSpace.s2,
    runSpacing: AppSpace.s2,
    children: [
      for (final color in LocationColor.values) PersonBadge.lead(color: color),
      const PersonBadge.student(),
    ],
  );
}
