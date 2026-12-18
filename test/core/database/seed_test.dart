import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/database/seed.dart';
import 'package:shift_planner/features/employees/data/repositories/drift_person_repository.dart';
import 'package:shift_planner/features/locations/data/repositories/drift_location_repository.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_absence_repository.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_shift_repository.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  // A fixed week without holidays: Mon 7 Dec 2026.
  final monday = DateTime(2026, 12, 7);

  setUp(() async {
    db = openTestDatabase();
    await seed(db, weekStart: monday);
  });
  tearDown(() => db.close());

  /// The seeded week, read back through the real repositories.
  Future<ScheduleContext> seededWeek() async {
    final nextMonday = DateTime(2026, 12, 14);
    final locations = DriftLocationRepository(db);
    final people = await DriftPersonRepository(db).watchAll().first;
    final places = await locations.watchAll().first;

    return ScheduleContext(
      weekStart: monday,
      shifts: await DriftShiftRepository(db)
          .watchBetween(monday, nextMonday)
          .first,
      people: {for (final p in people) p.id: p},
      locations: {for (final l in places) l.id: l},
      openingHours: await locations.watchOpeningHours().first,
      closures: await locations.watchClosures().first,
      absences: await DriftAbsenceRepository(db)
          .watchBetween(monday, nextMonday)
          .first,
    );
  }

  test('creates the bakehouse, three shops and eleven people', () async {
    final context = await seededWeek();

    expect(context.locations, hasLength(4));
    expect(context.locations.values.where((l) => l.isShop), hasLength(3));
    expect(context.people, hasLength(11));
  });

  test('gives every location a lead', () async {
    final context = await seededWeek();

    expect(
      context.locations.values.map((l) => l.personInChargeId),
      everyElement(isNotNull),
    );
  });

  test('puts every shift inside the seeded week', () async {
    final context = await seededWeek();

    expect(context.shifts, isNotEmpty);
    expect(
      context.shifts.map((s) => s.start.isBefore(monday)),
      everyElement(isFalse),
    );
  });

  test('has no shift that would be blocked', () async {
    final context = await seededWeek();
    const engine = RulesEngine.standard();

    for (final shift in context.shifts) {
      expect(
        engine.checkShift(shift, context).hasBlocking,
        isFalse,
        reason: '$shift is blocked',
      );
    }
  });

  test('has exactly the two deliberate warnings', () async {
    final violations = const RulesEngine.standard().checkWeek(
      await seededWeek(),
    );

    expect(
      violations.map((v) => v.rule),
      unorderedEquals([RuleId.studentWeekday, RuleId.noSellerCoverage]),
    );

    final student = violations.singleWhere(
      (v) => v.rule == RuleId.studentWeekday,
    );
    expect(student.personId, 'lien');

    final gap = violations.singleWhere(
      (v) => v.rule == RuleId.noSellerCoverage,
    );
    expect(gap.locationId, SeedIds.destelbergen);
    expect(gap.date, DateTime(2026, 12, 10)); // Thursday
  });

  test('works for a week that crosses into a new month and year', () async {
    final other = openTestDatabase();
    addTearDown(other.close);

    await seed(other, weekStart: DateTime(2026, 12, 28));

    final shifts = await DriftShiftRepository(other)
        .watchBetween(DateTime(2026, 12, 28), DateTime(2027, 1, 4))
        .first;
    expect(shifts, isNotEmpty);
    expect(shifts.last.start.year, 2027);
  });
}
