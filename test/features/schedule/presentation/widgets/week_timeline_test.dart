import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/location_group_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';

/// Monday 14 December 2026.
final _monday = DateTime(2026, 12, 14);

/// [hour] o'clock, [day] days after [_monday].
DateTime _at(int day, int hour) =>
    DateTime(_monday.year, _monday.month, _monday.day + day, hour);

Person _person(
  String id,
  String firstName,
  JobFunction job,
  String home, {
  bool isStudent = false,
}) => Person(
  id: id,
  firstName: firstName,
  lastName: 'Peeters',
  jobFunction: job,
  contractHours: 38,
  homeLocationId: home,
  isStudent: isStudent,
);

/// A small week: Tom leads Gent, Lien is a student who breaks a rule on
/// Wednesday, Pieter bakes on Monday, and Tom has an exam on Thursday.
WeekGrid _sampleGrid() {
  final context = ScheduleContext(
    weekStart: _monday,
    locations: const {
      'gent': Location(
        id: 'gent',
        name: 'Gent',
        type: LocationType.shop,
        color: LocationColor.blue,
        personInChargeId: 'tom',
      ),
      'bakehouse': Location(
        id: 'bakehouse',
        name: 'Bakehouse',
        type: LocationType.bakehouse,
        color: LocationColor.amber,
      ),
    },
    people: {
      'tom': _person('tom', 'Tom', JobFunction.seller, 'gent'),
      'lien': _person(
        'lien',
        'Lien',
        JobFunction.seller,
        'gent',
        isStudent: true,
      ),
      'pieter': _person('pieter', 'Pieter', JobFunction.baker, 'bakehouse'),
    },
    shifts: [
      Shift(
        id: 's-tom',
        personId: 'tom',
        locationId: 'gent',
        start: _at(1, 7),
        end: _at(1, 15),
      ),
      Shift(
        id: 's-lien',
        personId: 'lien',
        locationId: 'gent',
        start: _at(2, 14),
        end: _at(2, 18),
      ),
      Shift(
        id: 's-pieter',
        personId: 'pieter',
        locationId: 'bakehouse',
        start: _at(0, 3),
        end: _at(0, 11),
      ),
    ],
    absences: [
      Absence(
        id: 'a-tom',
        personId: 'tom',
        start: _at(3, 0),
        end: _at(4, 0),
        type: AbsenceType.exam,
      ),
    ],
  );

  return buildWeekGrid(context, const [
    RuleViolation(
      rule: RuleId.studentWeekday,
      severity: Severity.warn,
      shiftId: 's-lien',
      personId: 'lien',
    ),
  ]);
}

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
            grid: _sampleGrid(),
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
      expect(added?.$2, _monday);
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
