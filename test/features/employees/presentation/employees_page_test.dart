import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/core/widgets/person_badge.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/use_cases/archive_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/restore_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/save_employee.dart';
import 'package:shift_planner/features/employees/presentation/employees_page.dart';
import 'package:shift_planner/features/employees/presentation/providers/archive_employee_providers.dart';
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/employees/presentation/providers/save_employee_provider.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employee_dialog.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_hours_provider.dart';

import '../../../helpers/recording_location_repository.dart';
import '../../../helpers/recording_person_repository.dart';

Person _person(
  String id,
  String firstName,
  String homeLocationId, {
  bool isStudent = false,
  double contractHours = 24,
}) => Person(
  id: id,
  firstName: firstName,
  lastName: 'Peeters',
  jobFunction: JobFunction.seller,
  contractHours: contractHours,
  homeLocationId: homeLocationId,
  isStudent: isStudent,
);

/// Tom leads Gent, Lien is a student there, Pieter bakes on a small
/// contract, and An left. Their ids match the sample week's shifts: Tom
/// and Pieter 8 hours, Lien 4.
final List<Person> _staff = [
  _person('tom', 'Tom', 'gent'),
  _person('lien', 'Lien', 'gent', isStudent: true),
  _person('pieter', 'Pieter', 'bakehouse', contractHours: 6),
  _person('an', 'An', 'gent').archive(DateTime(2026, 12)),
];

const _locations = [
  Location(
    id: 'gent',
    name: 'Gent',
    type: LocationType.shop,
    color: LocationColor.blue,
    personInChargeId: 'tom',
  ),
  Location(
    id: 'bakehouse',
    name: 'Bakehouse',
    type: LocationType.bakehouse,
    color: LocationColor.amber,
  ),
];

void main() {
  late RecordingPersonRepository people;
  late RecordingLocationRepository locations;

  /// Shows the page with [staff]; with [settle] false it returns while
  /// things are still coming in.
  Future<void> pumpPage(
    WidgetTester tester, {
    List<Person>? staff,
    bool settle = true,
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    people = RecordingPersonRepository();
    locations = RecordingLocationRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allPeopleProvider.overrideWith(
            (ref) => Stream.value(staff ?? _staff),
          ),
          locationsProvider.overrideWith((ref) => Stream.value(_locations)),
          // The sample week's hours: Tom and Pieter 8, Lien 4.
          weekHoursProvider.overrideWith(
            (ref) async => const {'tom': 8.0, 'lien': 4.0, 'pieter': 8.0},
          ),
          saveEmployeeProvider.overrideWithValue(
            SaveEmployee(
              people: people,
              locations: locations,
              newId: () => 'new-id',
            ),
          ),
          archiveEmployeeProvider.overrideWithValue(
            ArchiveEmployee(
              people: people,
              locations: locations,
              now: () => DateTime(2026, 12, 28),
            ),
          ),
          restoreEmployeeProvider.overrideWithValue(
            RestoreEmployee(people: people, locations: locations),
          ),
        ],
        child: MaterialApp(
          theme: buildTheme(AppTheme.light),
          home: const Scaffold(body: EmployeesPage()),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('lists the people by home location', (tester) async {
    await pumpPage(tester);

    expect(find.text('Gent'), findsOneWidget);
    expect(find.text('Bakehouse'), findsOneWidget);
    expect(find.text('Tom Peeters'), findsOneWidget);
    expect(find.text('Pieter Peeters'), findsOneWidget);
  });

  testWidgets('marks the lead and the student', (tester) async {
    await pumpPage(tester);

    Finder badgesOf(String personId) => find.descendant(
      of: find.byKey(ValueKey('employee-$personId')),
      matching: find.byType(PersonBadge),
    );

    expect(badgesOf('tom'), findsOneWidget);
    expect(badgesOf('lien'), findsOneWidget);
    expect(badgesOf('pieter'), findsNothing);
  });

  testWidgets('puts the lead first in their group', (tester) async {
    await pumpPage(tester);

    // Lien comes before Tom by name, but Tom leads Gent.
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('employee-tom'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const ValueKey('employee-lien'))).dy,
      ),
    );
  });

  testWidgets('shows the contract and the hours planned this week', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('24 h / week'), findsNWidgets(2));
    expect(find.text('8 / 24 h'), findsOneWidget);
    expect(find.textContaining('Scheduled in week'), findsOneWidget);
  });

  testWidgets('grows the hours bar once the row is in', (tester) async {
    await pumpPage(tester, settle: false);
    final tomsBar = find.descendant(
      of: find.byKey(const ValueKey('employee-tom')),
      matching: find.byType(LinearProgressIndicator),
    );
    // The people, then the hours, arrive over a few frames.
    for (var frame = 0; frame < 5 && tomsBar.evaluate().isEmpty; frame++) {
      await tester.pump();
    }
    double fillOf() => tester.widget<LinearProgressIndicator>(tomsBar).value!;

    // Still empty while the row comes in.
    expect(fillOf(), 0);

    await tester.pumpAndSettle();

    // Tom: 8 of his 24 hours.
    expect(fillOf(), closeTo(8 / 24, 0.001));
  });

  testWidgets('makes hours over the contract stand out', (tester) async {
    await pumpPage(tester);

    // Pieter: 8 hours planned on a 6-hour contract.
    final overContract = tester.widget<Text>(find.text('8 / 6 h'));
    expect(overContract.style?.fontWeight, FontWeight.w600);
  });

  testWidgets('says how to edit someone', (tester) async {
    await pumpPage(tester);

    expect(find.text('Click a name to edit that person.'), findsOneWidget);
  });

  testWidgets('leaves out who was archived', (tester) async {
    await pumpPage(tester);

    expect(find.text('An Peeters'), findsNothing);
  });

  testWidgets('offers to add someone when nobody works here', (tester) async {
    await pumpPage(tester, staff: const []);

    expect(find.text('No employees yet'), findsOneWidget);
    expect(find.text('Add an employee'), findsOneWidget);
  });

  testWidgets('adds a new employee, and says so', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(EmployeesPage.newEmployeeKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'First name'),
      'Sofie',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Last name'), 'Maes');
    // The dialog's Sales, not the job column of the table behind it.
    await tester.tap(
      find.descendant(
        of: find.byType(EmployeeDialog),
        matching: find.text('Sales'),
      ),
    );
    await tester.enterText(find.widgetWithText(TextField, 'Contract'), '24');
    await tester.tap(find.byKey(EmployeeDialog.saveButtonKey));
    await tester.pumpAndSettle();

    expect(people.saved.single.id, 'new-id');
    expect(people.saved.single.homeLocationId, 'gent');
    expect(find.text('Added Sofie Maes.'), findsOneWidget);
  });

  testWidgets('opens someone to edit them', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Tom Peeters'));
    await tester.pumpAndSettle();

    expect(find.text('Edit employee'), findsOneWidget);
    // Tom leads Gent: the box is ticked.
    expect(
      tester.widget<CheckboxListTile>(find.byKey(EmployeeDialog.leadKey)).value,
      isTrue,
    );
  });

  group('archiving', () {
    Future<void> archiveTom(WidgetTester tester) async {
      await pumpPage(tester);
      await tester.tap(find.text('Tom Peeters'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EmployeeDialog.archiveKey));
      await tester.pumpAndSettle();
    }

    testWidgets('archives someone, and ends their lead', (tester) async {
      await archiveTom(tester);

      expect(people.archived.single.id, 'tom');
      expect(locations.leadChanges, [(locationId: 'gent', personId: null)]);
      expect(find.text('Archived Tom Peeters.'), findsOneWidget);
    });

    testWidgets('can be undone, lead included', (tester) async {
      await archiveTom(tester);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(people.restored, ['tom']);
      expect(locations.leadChanges.last, (locationId: 'gent', personId: 'tom'));
    });
  });

  testWidgets('counts who is active and who was archived', (tester) async {
    await pumpPage(tester);

    expect(find.text('3 active'), findsOneWidget);
    expect(find.text('Active 3'), findsOneWidget);
    expect(find.text('Archived 1'), findsOneWidget);
  });

  group('the archived list', () {
    Future<void> showArchived(
      WidgetTester tester, {
      List<Person>? staff,
    }) async {
      await pumpPage(tester, staff: staff);
      // The tab, whatever its count.
      await tester.tap(find.textContaining(RegExp(r'^Archived \d+$')));
      await tester.pumpAndSettle();
    }

    testWidgets('shows who was archived, with the same columns', (
      tester,
    ) async {
      await showArchived(tester);

      expect(find.text('An Peeters'), findsOneWidget);
      expect(find.text('Tom Peeters'), findsNothing);
      // No shifts in the shown week: none planned, not unknown.
      expect(find.text('0 / 24 h'), findsOneWidget);
      expect(find.textContaining('Scheduled in week'), findsOneWidget);
      expect(find.text('Restore'), findsOneWidget);
    });

    testWidgets('restores someone, and says so', (tester) async {
      await showArchived(tester);

      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      expect(people.restored, ['an']);
      expect(find.text('An Peeters is active again.'), findsOneWidget);
    });

    testWidgets('does not open an archived person to edit', (tester) async {
      await showArchived(tester);

      await tester.tap(find.text('An Peeters'));
      await tester.pumpAndSettle();

      expect(find.byType(EmployeeDialog), findsNothing);
    });

    testWidgets('says what archiving does when nobody was archived', (
      tester,
    ) async {
      await showArchived(tester, staff: [_person('tom', 'Tom', 'gent')]);

      expect(
        find.text(
          'No archived employees. Archiving keeps past shifts but removes '
          'someone from new weeks.',
        ),
        findsOneWidget,
      );
      // Under the table's heading, as in the design.
      expect(find.textContaining('Scheduled in week'), findsOneWidget);
    });
  });
}
