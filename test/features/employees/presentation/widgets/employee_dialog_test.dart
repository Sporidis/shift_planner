import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_draft.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employee_dialog.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

const _tom = Person(
  id: 'tom',
  firstName: 'Tom',
  lastName: 'Claes',
  jobFunction: JobFunction.seller,
  contractHours: 38,
  homeLocationId: 'gent',
);

/// Gent, led by Tom, and the bakehouse.
const _locations = {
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
};

/// What the dialog gave back, once it closed.
class _Outcome {
  EmployeeDialogChoice? choice;
  bool closed = false;

  /// The filled-in form, when the manager chose to save.
  EmployeeDraft? get saved => switch (choice) {
    SaveEmployeeChoice(:final draft) => draft,
    _ => null,
  };
}

void main() {
  /// Opens the dialog for [draft] on a wide screen, and keeps what it
  /// gives back in the returned outcome.
  Future<_Outcome> openDialog(
    WidgetTester tester, [
    EmployeeDraft draft = const EmployeeDraft(homeLocationId: 'gent'),
  ]) async {
    tester.view
      ..physicalSize = const Size(1200, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final outcome = _Outcome();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                outcome
                  ..choice = await showEmployeeDialog(
                    context,
                    draft: draft,
                    locations: _locations,
                    people: const {'tom': _tom},
                  )
                  ..closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return outcome;
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> fillInSofie(WidgetTester tester) async {
    await tester.enterText(field('First name'), 'Sofie');
    await tester.enterText(field('Last name'), 'Peeters');
    await tester.tap(find.text('Sales'));
    await tester.enterText(field('Contract'), '24,5');
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(EmployeeDialog.saveButtonKey));
    await tester.pumpAndSettle();
  }

  group('a new employee', () {
    testWidgets('opens empty, without errors yet', (tester) async {
      await openDialog(tester);

      expect(find.text('New employee'), findsOneWidget);
      expect(find.text('Add employee'), findsOneWidget);
      expect(find.text('Enter a first name.'), findsNothing);
    });

    testWidgets('says what is missing when saved too soon', (tester) async {
      final outcome = await openDialog(tester);

      await save(tester);

      expect(outcome.closed, isFalse);
      expect(find.text('Enter a first name.'), findsOneWidget);
      expect(find.text('Enter a last name.'), findsOneWidget);
      expect(find.text('Choose baker or sales.'), findsOneWidget);
      expect(find.text('Enter the contract hours.'), findsOneWidget);
    });

    testWidgets('says what is wrong with a field once typed in', (
      tester,
    ) async {
      await openDialog(tester);

      await tester.enterText(field('Contract'), '50');
      await tester.pump();

      expect(find.text('Contract hours are between 1 and 40.'), findsOneWidget);
      // The other fields were not touched yet.
      expect(find.text('Enter a first name.'), findsNothing);
    });

    testWidgets('gives the filled-in form back', (tester) async {
      final outcome = await openDialog(tester);
      await fillInSofie(tester);

      await save(tester);

      final person = outcome.saved?.toPerson();
      expect(person?.fullName, 'Sofie Peeters');
      expect(person?.jobFunction, JobFunction.seller);
      expect(person?.contractHours, 24.5);
      expect(person?.homeLocationId, 'gent');
    });
  });

  group('an existing employee', () {
    testWidgets('opens with their details', (tester) async {
      await openDialog(tester, EmployeeDraft.of(_tom, isLead: true));

      expect(find.text('Edit employee'), findsOneWidget);
      expect(find.text('Tom'), findsOneWidget);
      expect(find.text('38'), findsOneWidget);
    });
  });

  group('the lead', () {
    testWidgets('warns who gets replaced', (tester) async {
      await openDialog(tester);
      await fillInSofie(tester);

      await tester.tap(find.byKey(EmployeeDialog.leadKey));
      await tester.pump();

      expect(
        find.text(
          'Tom is lead of Gent now. Saving makes Sofie the lead instead.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('cannot be chosen for a student, and says why', (tester) async {
      await openDialog(tester);
      await fillInSofie(tester);
      await tester.tap(find.byKey(EmployeeDialog.leadKey));
      await tester.pump();

      await tester.tap(find.text('Student'));
      await tester.pump();

      final lead = tester.widget<CheckboxListTile>(
        find.byKey(EmployeeDialog.leadKey),
      );
      expect(lead.value, isFalse);
      expect(lead.onChanged, isNull);
      expect(find.text("Students can't be a lead"), findsOneWidget);
    });

    testWidgets('can be chosen in the bakehouse too', (tester) async {
      await openDialog(
        tester,
        const EmployeeDraft(homeLocationId: 'bakehouse'),
      );

      final lead = tester.widget<CheckboxListTile>(
        find.byKey(EmployeeDialog.leadKey),
      );
      expect(lead.onChanged, isNotNull);
      expect(find.text('Lead of Bakehouse'), findsOneWidget);
    });
  });

  group('archive', () {
    testWidgets('is not offered for a new employee', (tester) async {
      await openDialog(tester);

      expect(find.byKey(EmployeeDialog.archiveKey), findsNothing);
    });

    testWidgets('is not offered for someone archived already', (tester) async {
      await openDialog(
        tester,
        EmployeeDraft.of(_tom.archive(DateTime(2026, 12)), isLead: false),
      );

      expect(find.byKey(EmployeeDialog.archiveKey), findsNothing);
    });

    testWidgets('gives back who to archive', (tester) async {
      final outcome = await openDialog(
        tester,
        EmployeeDraft.of(_tom, isLead: true),
      );

      await tester.tap(find.byKey(EmployeeDialog.archiveKey));
      await tester.pumpAndSettle();

      expect(
        outcome.choice,
        isA<ArchiveEmployeeChoice>().having(
          (choice) => choice.personId,
          'personId',
          'tom',
        ),
      );
    });
  });

  testWidgets('gives nothing back when cancelled', (tester) async {
    final outcome = await openDialog(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(outcome.closed, isTrue);
    expect(outcome.saved, isNull);
  });
}
