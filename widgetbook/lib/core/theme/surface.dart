import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/surface.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(name: 'Playground', type: Surface)
Widget buildSurfacePlayground(BuildContext context) {
  final level = context.knobs.object.dropdown(
    label: 'Level',
    options: SurfaceLevel.values,
    labelBuilder: (level) => level.name,
  );
  final text = context.knobs.string(
    label: 'Text',
    initialValue: 'Surface content',
  );

  return Padding(
    padding: const EdgeInsets.all(AppSpace.s6),
    child: Surface(
      level: level,
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Text(text),
    ),
  );
}

@widgetbook.UseCase(name: 'Well inside raised', type: Surface)
Widget buildSurfaceInContext(BuildContext context) {
  return const Padding(
    padding: EdgeInsets.all(AppSpace.s6),
    child: Surface(
      padding: EdgeInsets.all(AppSpace.s4),
      child: Surface(
        level: SurfaceLevel.well,
        radius: AppRadius.md,
        padding: EdgeInsets.all(AppSpace.s3),
        child: Text('Input'),
      ),
    ),
  );
}
