import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_picker.dart';

PersonChoice _choice(
  String firstName,
  Availability availability,
  String status, {
  JobFunction job = JobFunction.seller,
}) => PersonChoice(
  person: Person(
    id: firstName.toLowerCase(),
    firstName: firstName,
    lastName: 'Peeters',
    jobFunction: job,
    contractHours: 38,
    homeLocationId: 'gent',
  ),
  availability: availability,
  status: status,
  homeLocationName: 'Gent',
  weekHours: const Duration(hours: 8),
);

final List<PersonChoice> _choices = [
  _choice('Lien', Availability.free, 'Free'),
  _choice('Tom', Availability.working, '07-15 Gent'),
  _choice('Ellen', Availability.absent, 'Leave', job: JobFunction.baker),
];

void main() {
  Future<List<Person>> pumpPicker(WidgetTester tester) async {
    final picked = <Person>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: PersonPicker(
              choices: _choices,
              personId: 'tom',
              dayLabel: 'Tuesday 15',
              onChanged: picked.add,
            ),
          ),
        ),
      ),
    );
    return picked;
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Tom Peeters'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the chosen person and their week', (tester) async {
    await pumpPicker(tester);

    expect(find.text('Tom Peeters'), findsOneWidget);
    expect(find.text('Sales · 8 / 38 h'), findsOneWidget);
  });

  testWidgets('groups people by whether they are free that day', (
    tester,
  ) async {
    await pumpPicker(tester);
    await open(tester);

    expect(find.text('Free on Tuesday 15'), findsOneWidget);
    expect(find.text('Already working on Tuesday 15'), findsOneWidget);
    expect(find.text('Absent'), findsOneWidget);
    expect(find.text('07-15 Gent'), findsOneWidget);

    double topOf(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(topOf('Lien Peeters'), lessThan(topOf('Ellen Peeters')));
  });

  testWidgets('gives back the person tapped', (tester) async {
    final picked = await pumpPicker(tester);
    await open(tester);

    await tester.tap(find.text('Lien Peeters'));
    await tester.pumpAndSettle();

    expect(picked.single.id, 'lien');
  });

  testWidgets('finds people by name', (tester) async {
    await pumpPicker(tester);
    await open(tester);

    await tester.enterText(find.byType(TextField), 'ell');
    await tester.pumpAndSettle();

    expect(find.text('Ellen Peeters'), findsOneWidget);
    expect(find.text('Lien Peeters'), findsNothing);
  });

  testWidgets('says so when nobody matches', (tester) async {
    await pumpPicker(tester);
    await open(tester);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();

    expect(find.text('Nobody matches.'), findsOneWidget);
  });
}
