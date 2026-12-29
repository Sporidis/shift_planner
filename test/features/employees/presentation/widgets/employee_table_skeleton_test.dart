import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employee_table.dart';

void main() {
  for (final width in [400.0, 1400.0]) {
    testWidgets('fits a ${width.toInt()} px window', (tester) async {
      tester.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(AppTheme.light),
          home: const Scaffold(body: EmployeeTableSkeleton()),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
