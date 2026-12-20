import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/location_group_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';

import '../../../../helpers/sample_week_grid.dart';

void main() {
  Future<void> pumpTimeline(
    WidgetTester tester, {
    void Function(Shift shift)? onShiftTap,
    void Function(Person person, DateTime day)? onAddShift,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: WeekTimeline(
            grid: sampleWeekGrid(),
            onShiftTap: onShiftTap,
            onAddShift: onAddShift,
          ),
        ),
      ),
    );
  }

  /// The bar of the shift that starts at [hour] o'clock.
  Finder barAt(int hour) => find.byWidgetPredicate(
    (widget) => widget is ShiftBar && widget.start.hour == hour,
  );

  group('lays out', () {
    testWidgets('a header for every day', (tester) async {
      await pumpTimeline(tester);

      expect(find.byType(DayHeader), findsNWidgets(7));
    });

    testWidgets('how many people there are', (tester) async {
      await pumpTimeline(tester);

      expect(find.text('3 people'), findsOneWidget);
    });

    testWidgets('the shops above the bakehouse', (tester) async {
      await pumpTimeline(tester);
      double topOf(String name) => tester
          .getTopLeft(
            find.descendant(
              of: find.byType(LocationGroupHeader),
              matching: find.text(name),
            ),
          )
          .dy;

      expect(topOf('Gent'), lessThan(topOf('Bakehouse')));
    });

    testWidgets('everyone with their job', (tester) async {
      await pumpTimeline(tester);

      expect(find.text('Tom Peeters'), findsOneWidget);
      expect(find.text('Pieter Peeters'), findsOneWidget);
      expect(find.text(jobLabel(JobFunction.baker)), findsOneWidget);
    });

    testWidgets('a bar for every shift', (tester) async {
      await pumpTimeline(tester);

      expect(find.byType(ShiftBar), findsNWidgets(3));
    });

    testWidgets('an absence with its reason', (tester) async {
      await pumpTimeline(tester);

      expect(find.text(absenceLabel(AbsenceType.exam)), findsOneWidget);
    });
  });

  testWidgets('explains a broken rule on its bar', (tester) async {
    await pumpTimeline(tester);

    expect(tester.widget<ShiftBar>(barAt(14)).warnings, [
      ruleMessage(RuleId.studentWeekday),
    ]);
    expect(tester.widget<ShiftBar>(barAt(7)).warnings, isEmpty);
  });

  testWidgets('reports a tapped shift', (tester) async {
    Shift? tapped;
    await pumpTimeline(tester, onShiftTap: (shift) => tapped = shift);

    await tester.tap(barAt(7));

    expect(tapped?.id, 's-tom');
  });

  group('the add button', () {
    testWidgets('reports who and which day', (tester) async {
      final semantics = tester.ensureSemantics();
      (Person, DateTime)? added;
      await pumpTimeline(
        tester,
        onAddShift: (person, day) => added = (person, day),
      );

      await tester.tap(find.bySemanticsLabel('Add shift for Tom on Monday'));

      expect(added?.$1.id, 'tom');
      expect(added?.$2, sampleMonday);
      semantics.dispose();
    });

    testWidgets('is not there without onAddShift', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpTimeline(tester);

      expect(find.bySemanticsLabel(RegExp('Add shift')), findsNothing);
      semantics.dispose();
    });
  });

  testWidgets('scrolls sideways on a narrow screen', (tester) async {
    tester.view
      ..physicalSize = const Size(600, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpTimeline(tester);

    // Overflowing would be reported as an exception by the test framework.
    expect(tester.takeException(), isNull);
    // The days keep their room: the grid stays minWidth wide and scrolls.
    expect(
      tester.getSize(find.byType(DayHeader).first).width,
      closeTo((WeekTimeline.minWidth - WeekTimeline.personColumnWidth) / 7, 1),
    );
  });
}
