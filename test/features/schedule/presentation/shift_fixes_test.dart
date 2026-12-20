import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/shift_fixes.dart';

import '../../../helpers/sample_week_grid.dart';

const _engine = RulesEngine.standard();

// The sample week: Tom works Tuesday 07-15 in Gent, Lien Wednesday 14-18,
// Pieter bakes Monday 03-11. It has no opening hours.

/// A draft on [day] (0 = Monday) from [from] to [to], in hours.
ShiftDraft _draft(
  String personId,
  int day, {
  required num from,
  required num to,
  String locationId = 'gent',
}) => ShiftDraft(
  personId: personId,
  locationId: locationId,
  day: DateTime(sampleMonday.year, sampleMonday.month, sampleMonday.day + day),
  startTime: Duration(minutes: (from * 60).round()),
  endTime: Duration(minutes: (to * 60).round()),
);

/// The labels of the fixes for [draft]'s violation of [rule].
List<String> _fixLabels(
  ShiftDraft draft,
  RuleId rule, {
  ScheduleContext? schedule,
}) {
  final context = schedule ?? sampleContext();
  final violation = checkDraft(
    draft,
    context,
    _engine,
  ).violations.firstWhere((found) => found.rule == rule);
  return [
    for (final fix in fixesFor(
      violation,
      draft: draft,
      schedule: context,
      engine: _engine,
    ))
      fix.label,
  ];
}

void main() {
  group('an overlap', () {
    test('moves the draft next to the shift it overlaps, joining it', () {
      expect(_fixLabels(_draft('tom', 1, from: 7, to: 13), RuleId.overlap), [
        "Extend Tom's shift to 17:00",
        "Start Tom's shift at 05:00",
      ]);
    });

    test('stays inside the opening hours', () {
      final open = sampleContext().copyWithOpeningHours(const [
        OpeningHours(
          locationId: 'gent',
          weekday: DateTime.tuesday,
          opensAt: Duration(hours: 7),
          closesAt: Duration(hours: 18),
        ),
      ]);

      expect(
        _fixLabels(
          _draft('tom', 1, from: 7, to: 13),
          RuleId.overlap,
          schedule: open,
        ),
        ["Extend Tom's shift to 17:00"],
      );
    });
  });

  test('makes a short shift 3 hours, from the same start', () {
    expect(_fixLabels(_draft('tom', 0, from: 7, to: 9), RuleId.shiftLength), [
      'Make it 07:00-10:00',
    ]);
  });

  test('shortens a shift to what is left of a 10 hour day', () {
    // Lien already works 14-18; 06-13 would make 11 hours.
    expect(_fixLabels(_draft('lien', 2, from: 6, to: 13), RuleId.workingDay), [
      'Make it 06:00-12:00',
    ]);
  });

  test('starts a shift 11 hours after the one before it', () {
    // Tom works Tuesday until 15:00; Wednesday 01-07 leaves 10 hours.
    expect(_fixLabels(_draft('tom', 2, from: 1, to: 7), RuleId.restTime), [
      'Start at 02:00',
    ]);
  });

  test('moves a baker to the bakehouse', () {
    expect(
      _fixLabels(_draft('pieter', 1, from: 7, to: 13), RuleId.functionMismatch),
      ['Use Bakehouse'],
    );
  });

  test('offers nothing when the answer is the manager to choose', () {
    // A student on a weekday is often on purpose.
    expect(
      _fixLabels(_draft('lien', 3, from: 7, to: 13), RuleId.studentWeekday),
      isEmpty,
    );
  });

  test('gives the draft with the fix in it', () {
    final draft = _draft('tom', 0, from: 7, to: 9);
    final violation = checkDraft(
      draft,
      sampleContext(),
      _engine,
    ).violations.single;

    final fix = fixesFor(
      violation,
      draft: draft,
      schedule: sampleContext(),
      engine: _engine,
    ).single;

    expect(fix.draft.startTime, const Duration(hours: 7));
    expect(fix.draft.endTime, const Duration(hours: 10));
    expect(fix.draft.personId, 'tom');
  });
}

extension on ScheduleContext {
  /// This context with [hours] as its opening hours.
  ScheduleContext copyWithOpeningHours(List<OpeningHours> hours) =>
      ScheduleContext(
        weekStart: weekStart,
        shifts: shifts,
        people: people,
        locations: locations,
        openingHours: hours,
        closures: closures,
        absences: absences,
      );
}
