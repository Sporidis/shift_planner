import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/day_strip.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';

import '../../../helpers/sample_week_grid.dart';

/// Tuesday in the sample week: Tom works there 07:00-15:00 in Gent.
final _tuesday = DateTime(2026, 12, 15);

/// A draft for [personId] on Tuesday from [from] to [to] (hours).
ShiftDraft _draft(
  String personId, {
  required int from,
  required int to,
  String locationId = 'gent',
}) => ShiftDraft(
  personId: personId,
  locationId: locationId,
  day: _tuesday,
  startTime: Duration(hours: from),
  endTime: Duration(hours: to),
);

DayStrip _stripFor(ShiftDraft draft, {ScheduleContext? context}) =>
    buildDayStrip(
      checkDraft(
        draft,
        context ?? sampleContext(),
        const RulesEngine.standard(),
      ),
    );

void main() {
  test('puts the draft person first, with the new shift', () {
    final strip = _stripFor(_draft('lien', from: 15, to: 18));

    final firstRow = strip.rows.first;
    expect(firstRow.name, 'Lien');
    expect(firstRow.isDraftPerson, isTrue);
    expect(firstRow.bars.single.kind, StripBarKind.draft);
  });

  test('shows the others who work at that location that day', () {
    final strip = _stripFor(_draft('lien', from: 15, to: 18));

    expect(strip.rows.map((row) => row.name), ['Lien', 'Tom']);
    expect(strip.rows.last.bars.single.kind, StripBarKind.existing);
  });

  test('marks the shift the draft overlaps, and puts the draft under it', () {
    final strip = _stripFor(_draft('tom', from: 7, to: 13));

    final tomsRow = strip.rows.single;
    expect(tomsRow.bars.map((bar) => bar.kind), [
      StripBarKind.conflicting,
      StripBarKind.blockedDraft,
    ]);
    expect(tomsRow.bars.last.lane, 1);
    expect(tomsRow.lanes, 2);
  });

  test('shows a joined shift as one new bar', () {
    final strip = _stripFor(_draft('tom', from: 15, to: 17));

    final newBar = strip.rows.single.bars.single;
    expect(newBar.kind, StripBarKind.draft);
    expect(newBar.start.hour, 7);
    expect(newBar.end.hour, 17);
  });

  test("names another location for the person's shift elsewhere", () {
    final strip = _stripFor(
      _draft('tom', from: 16, to: 20, locationId: 'bakehouse'),
    );

    final morning = strip.rows.first.bars.first;
    expect(morning.otherLocationName, 'Gent');
  });

  test('says whether anyone else works there', () {
    expect(_stripFor(_draft('tom', from: 16, to: 20)).isAlone, isTrue);
    expect(_stripFor(_draft('lien', from: 15, to: 18)).isAlone, isFalse);
  });

  test('has the opening hours of that day, or none when closed', () {
    final open = ScheduleContext(
      weekStart: sampleMonday,
      locations: sampleContext().locations,
      people: sampleContext().people,
      openingHours: const [
        OpeningHours(
          locationId: 'gent',
          weekday: DateTime.tuesday,
          opensAt: Duration(hours: 7),
          closesAt: Duration(hours: 18),
        ),
      ],
    );

    final strip = _stripFor(_draft('lien', from: 7, to: 13), context: open);

    expect(strip.openingHours?.opensAt, const Duration(hours: 7));
    expect(strip.openingHours?.closesAt, const Duration(hours: 18));
    expect(_stripFor(_draft('lien', from: 7, to: 13)).openingHours, isNull);
  });

  test('describes each row for screen readers', () {
    final strip = _stripFor(_draft('tom', from: 7, to: 13));

    expect(
      strip.rows.single.semanticLabel,
      'Tom: new shift 07:00 to 13:00, already works 07:00 to 15:00',
    );
  });

  test('ignores shifts on other days', () {
    final context = sampleContext().withShift(
      Shift(
        id: 'wednesday',
        personId: 'tom',
        locationId: 'gent',
        start: DateTime(2026, 12, 16, 7),
        end: DateTime(2026, 12, 16, 15),
      ),
    );

    final strip = _stripFor(_draft('lien', from: 15, to: 18), context: context);

    expect(strip.rows.map((row) => row.name), ['Lien', 'Tom']);
    expect(strip.rows.last.bars, hasLength(1));
  });
}
