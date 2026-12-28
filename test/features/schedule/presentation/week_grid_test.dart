import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/seed.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/providers/schedule_context_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_issues_provider.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';

import '../../../helpers/sample_week_grid.dart';
import '../../../helpers/test_container.dart';

/// The seeded week: Monday 7 December 2026.
final _seeded = DateTime(2026, 12, 7);

const _wednesday = 2;
const _thursday = 3;

void main() {
  /// The grid of the week starting [monday], built from the seed data
  /// through the real providers.
  Future<WeekGrid> gridOf(DateTime monday) async {
    final (:container, :db) = createTestContainer();
    await seed(db, weekStart: _seeded);
    container.read(selectedWeekProvider.notifier).show(monday);

    final context = await container.listenFuture(
      scheduleContextProvider.future,
    );
    final violations = await container.listenFuture(weekIssuesProvider.future);
    return buildWeekGrid(context, violations);
  }

  GridGroup groupOf(WeekGrid grid, String name) =>
      grid.groups.singleWhere((group) => group.location.name == name);

  GridRow rowOf(GridGroup group, String personId) =>
      group.rows.singleWhere((row) => row.person.id == personId);

  group('groups', () {
    test('come shops first, then the bakehouse, by name', () async {
      final grid = await gridOf(_seeded);

      expect(grid.groups.map((group) => group.location.name), [
        'Destelbergen',
        'Gent',
        'Melle',
        'Bakehouse',
      ]);
    });

    test('name their lead', () async {
      final grid = await gridOf(_seeded);

      expect(groupOf(grid, 'Gent').leadName, 'Tom');
      expect(groupOf(grid, 'Bakehouse').leadName, 'Pieter');
    });

    test('put the lead first, then everyone by name', () async {
      final grid = await gridOf(_seeded);

      expect(groupOf(grid, 'Gent').rows.map((row) => row.person.id), [
        'tom',
        'an',
        'lien',
        'sarah',
      ]);
    });
  });

  group('rows', () {
    test('always have seven days', () async {
      final grid = await gridOf(_seeded);

      for (final group in grid.groups) {
        for (final row in group.rows) {
          expect(row.days, hasLength(7), reason: row.person.id);
        }
      }
    });

    test('give a lead the color of their location', () async {
      final gent = groupOf(await gridOf(_seeded), 'Gent');

      expect(rowOf(gent, 'tom').leadColor, LocationColor.blue);
      expect(rowOf(gent, 'an').leadColor, isNull);
    });

    test('add up the hours of the week', () async {
      final gent = groupOf(await gridOf(_seeded), 'Gent');

      expect(rowOf(gent, 'tom').scheduledHours, 38);
      expect(rowOf(gent, 'lien').scheduledHours, 12);
      expect(rowOf(gent, 'sarah').scheduledHours, 0);
    });
  });

  group('cells', () {
    test('hold the shifts that start that day', () async {
      final lien = rowOf(groupOf(await gridOf(_seeded), 'Gent'), 'lien');

      expect(lien.days[_wednesday].shifts.map((shift) => shift.id), [
        's-lien-2',
      ]);
      expect(lien.days[_thursday].shifts, isEmpty);
    });

    test('know which rules a shift breaks', () async {
      final lien = rowOf(groupOf(await gridOf(_seeded), 'Gent'), 'lien');
      final wednesday = lien.days[_wednesday];

      expect(
        wednesday.violations['s-lien-2']?.map((violation) => violation.rule),
        [RuleId.studentWeekday],
      );
    });

    test("are listed with the whole week's issues", () async {
      final grid = await gridOf(_seeded);

      expect(
        grid.issues.map((issue) => issue.message),
        contains('Lien is a student and normally works weekends only.'),
      );
    });

    test('explain those rules in sentences', () async {
      final lien = rowOf(groupOf(await gridOf(_seeded), 'Gent'), 'lien');

      expect(lien.days[_wednesday].warnings['s-lien-2'], [
        'Lien is a student and normally works weekends only.',
      ]);
    });

    test('hold the absence of that day', () async {
      final eva = rowOf(groupOf(await gridOf(_seeded), 'Melle'), 'eva');

      expect(eva.days[_wednesday].absence?.id, 'a-eva-exam');
      expect(eva.days[_thursday].absence, isNull);
    });
  });

  group('days', () {
    test('have a dot for every shop, but not the bakehouse', () async {
      final grid = await gridOf(_seeded);

      expect(grid.days.first.coverage.map((shop) => shop.name), [
        'Destelbergen',
        'Gent',
        'Melle',
      ]);
    });

    test('mark a shop without sales staff as a gap', () async {
      final thursday = (await gridOf(_seeded)).days[_thursday];

      expect(
        {for (final shop in thursday.coverage) shop.name: shop.coverage},
        {
          'Destelbergen': Coverage.gap,
          'Gent': Coverage.covered,
          'Melle': Coverage.covered,
        },
      );
    });

    test('mark a closed shop as closed', () async {
      // The shops do not open on Mondays.
      final monday = (await gridOf(_seeded)).days.first;

      expect(
        monday.coverage.map((shop) => shop.coverage),
        everyElement(Coverage.closed),
      );
    });
  });

  group('the whole week', () {
    test('is not empty when it has shifts', () async {
      expect((await gridOf(_seeded)).isEmpty, isFalse);
    });

    test('is empty a week later, despite the Sunday shifts before', () async {
      final grid = await gridOf(DateTime(2026, 12, 14));

      expect(grid.isEmpty, isTrue);
    });
  });

  group('archived people', () {
    final monday = DateTime(2026, 12, 7);
    const gent = Location(
      id: 'gent',
      name: 'Gent',
      type: LocationType.shop,
      color: LocationColor.blue,
    );

    Person person(String id, {DateTime? archivedAt}) => Person(
      id: id,
      firstName: id,
      lastName: 'Test',
      jobFunction: JobFunction.seller,
      contractHours: 20,
      homeLocationId: 'gent',
      archivedAt: archivedAt,
    );

    test('keep their row in a week they worked', () {
      final context = ScheduleContext(
        weekStart: monday,
        locations: const {'gent': gent},
        people: {'old': person('old', archivedAt: DateTime(2027))},
        shifts: [
          Shift(
            id: 's1',
            personId: 'old',
            locationId: 'gent',
            start: DateTime(2026, 12, 8, 7),
            end: DateTime(2026, 12, 8, 15),
          ),
        ],
      );

      final grid = buildWeekGrid(context, const []);

      expect(grid.groups.single.rows.single.person.id, 'old');
    });

    test('have no row in a week they did not work', () {
      final context = ScheduleContext(
        weekStart: monday,
        locations: const {'gent': gent},
        people: {
          'old': person('old', archivedAt: DateTime(2026, 11)),
          'new': person('new'),
        },
      );

      final grid = buildWeekGrid(context, const []);

      expect(grid.groups.single.rows.map((row) => row.person.id), ['new']);
    });
  });

  test('needs a weekStart', () {
    expect(
      () => buildWeekGrid(const ScheduleContext(), const []),
      throwsArgumentError,
    );
  });

  group('issues', () {
    test('come with when and who, and their sentence', () {
      final grid = buildWeekGrid(sampleContext(), const [
        RuleViolation(
          rule: RuleId.studentWeekday,
          severity: Severity.warn,
          shiftId: 's-lien',
          personId: 'lien',
        ),
      ]);

      final issue = grid.issues.single;
      expect(issue.context, 'Wed 16 · Lien');
      expect(
        issue.message,
        'Lien is a student and normally works weekends only.',
      );
    });

    test('put blocking ones first, then go by day, the whole week last', () {
      const lienOnWednesday = RuleViolation(
        rule: RuleId.studentWeekday,
        severity: Severity.warn,
        shiftId: 's-lien',
        personId: 'lien',
      );
      const tomOverContract = RuleViolation(
        rule: RuleId.overContract,
        severity: Severity.warn,
        personId: 'tom',
      );
      const pieterOnMonday = RuleViolation(
        rule: RuleId.shiftLength,
        severity: Severity.warn,
        shiftId: 's-pieter',
        personId: 'pieter',
      );
      const tomOverlapping = RuleViolation(
        rule: RuleId.overlap,
        severity: Severity.block,
        shiftId: 's-tom',
        personId: 'tom',
      );

      final grid = buildWeekGrid(sampleContext(), const [
        lienOnWednesday,
        tomOverContract,
        pieterOnMonday,
        tomOverlapping,
      ]);

      expect(grid.issues.map((issue) => issue.violation), [
        tomOverlapping,
        pieterOnMonday,
        lienOnWednesday,
        tomOverContract,
      ]);
    });
  });
}
