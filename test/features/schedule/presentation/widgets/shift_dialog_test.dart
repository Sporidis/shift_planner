import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_picker.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_dialog.dart';

import '../../../../helpers/sample_week_grid.dart';

/// [day] days after the sample Monday, at midnight.
DateTime _day(int day) =>
    DateTime(sampleMonday.year, sampleMonday.month, sampleMonday.day + day);

/// The message for a draft that overlaps Tom's Tuesday shift.
const _tomsTuesdayOverlap =
    "Overlaps Tom's shift on Tuesday 15, 07:00-15:00 in Gent.";

const _monday = 0;
const _tuesday = 1;
const _thursday = 3;

/// A 07:00–13:00 draft for [personId] on [day].
ShiftDraft _draft(String personId, int day) => ShiftDraft(
  personId: personId,
  locationId: 'gent',
  day: _day(day),
  startTime: const Duration(hours: 7),
  endTime: const Duration(hours: 13),
);

/// What the dialog gave back, once it closed.
class _Outcome {
  ShiftDialogChoice? choice;
  bool closed = false;

  /// What to save, when the manager chose to save.
  JoinedShift? get saved => switch (choice) {
    SaveShiftChoice(:final joined) => joined,
    _ => null,
  };
}

void main() {
  /// Opens the dialog for [draft] in the sample week, and keeps what it
  /// gives back in the returned outcome.
  Future<_Outcome> openDialog(WidgetTester tester, ShiftDraft draft) async {
    // Tall enough for the whole dialog, so every button can be tapped.
    tester.view
      ..physicalSize = const Size(1000, 1200)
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
                  ..choice = await showShiftDialog(
                    context,
                    draft: draft,
                    schedule: sampleContext(),
                    rules: const RulesEngine.standard(),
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

  FilledButton saveButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(ShiftDialog.saveButtonKey));

  testWidgets('shows the draft it starts with', (tester) async {
    final semantics = tester.ensureSemantics();
    await openDialog(tester, _draft('tom', _monday));

    expect(find.text('Tom Peeters'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(DayPicker.keyFor(_day(_monday)))),
      isSemantics(isSelected: true),
    );
    expect(find.text('07:00 – 13:00'), findsOneWidget);
    expect(find.text('6 h'), findsOneWidget);
    semantics.dispose();
  });

  group('saving', () {
    testWidgets('gives the shift back when no rule is broken', (tester) async {
      final outcome = await openDialog(tester, _draft('tom', _monday));

      expect(find.text('Save'), findsOneWidget);
      expect(find.text('No rule problems.'), findsOneWidget);
      await tester.tap(find.byKey(ShiftDialog.saveButtonKey));
      await tester.pumpAndSettle();

      final draftShift = _draft('tom', _monday).toShift();
      expect(outcome.saved?.shift, draftShift);
      expect(outcome.saved?.isJoined, isFalse);
      expect(find.byType(ShiftDialog), findsNothing);
    });

    testWidgets('is allowed with a warning, and says so', (tester) async {
      // Lien is a student: a weekday is a warning, not a block.
      await openDialog(tester, _draft('lien', _thursday));

      expect(find.text('Save anyway'), findsOneWidget);
      expect(
        find.text('Lien is a student and normally works weekends only.'),
        findsOneWidget,
      );
      expect(saveButton(tester).onPressed, isNotNull);
    });

    testWidgets('is blocked by a blocking rule, which it names', (
      tester,
    ) async {
      // Tom already works Tuesday 07:00–15:00: this overlaps.
      await openDialog(tester, _draft('tom', _tuesday));

      expect(find.text("Can't save"), findsOneWidget);
      expect(find.text(_tomsTuesdayOverlap), findsOneWidget);
      expect(find.text('1 problem to fix'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
    });

    testWidgets('can be unblocked with a fix', (tester) async {
      await openDialog(tester, _draft('tom', _tuesday));

      await tester.tap(find.text("Extend Tom's shift to 17:00"));
      await tester.pumpAndSettle();

      expect(find.text(_tomsTuesdayOverlap), findsNothing);
      expect(find.text('15:00 – 17:00'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNotNull);
    });

    testWidgets('joins a shift right after an existing one', (tester) async {
      // Tom works Tuesday 07:00-15:00; 15:00-17:00 makes it 07:00-17:00.
      final outcome = await openDialog(
        tester,
        _draft('tom', _tuesday).copyWith(
          startTime: const Duration(hours: 15),
          endTime: const Duration(hours: 17),
        ),
      );

      expect(
        find.text(
          "Joins Tom's 07:00-15:00 shift. Saved as one shift: "
          '07:00-17:00 (10 h).',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ShiftDialog.saveButtonKey));
      await tester.pumpAndSettle();

      expect(outcome.saved?.shift.id, 's-tom');
      expect(outcome.saved?.shift.start.hour, 7);
      expect(outcome.saved?.shift.end.hour, 17);
    });
  });

  testWidgets('checks again while it is filled in', (tester) async {
    await openDialog(tester, _draft('tom', _tuesday));
    expect(find.text("Can't save"), findsOneWidget);

    await tester.tap(find.byKey(DayPicker.keyFor(_day(_monday))));
    await tester.pumpAndSettle();

    expect(find.text('Save'), findsOneWidget);
    expect(find.text(_tomsTuesdayOverlap), findsNothing);
  });

  testWidgets('moves a baker to the bakehouse', (tester) async {
    await openDialog(tester, _draft('tom', _monday));

    await tester.tap(find.text('Tom Peeters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pieter Peeters'));
    await tester.pumpAndSettle();

    final bakehouse = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Bakehouse'),
    );
    expect(bakehouse.selected, isTrue);
  });

  testWidgets('gives nothing back when cancelled', (tester) async {
    final outcome = await openDialog(tester, _draft('tom', _monday));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(outcome.closed, isTrue);
    expect(outcome.saved, isNull);
  });

  testWidgets('says it edits when it opens an existing shift', (tester) async {
    final tomsTuesday = sampleContext().shifts.firstWhere(
      (shift) => shift.id == 's-tom',
    );

    await openDialog(tester, ShiftDraft.of(tomsTuesday));

    expect(find.text('Edit shift'), findsOneWidget);
    // Its own older version is no clash: nothing to fix.
    expect(find.text('No rule problems.'), findsOneWidget);
  });

  group('delete', () {
    testWidgets('is not offered for a new shift', (tester) async {
      await openDialog(tester, _draft('tom', _monday));

      expect(find.byKey(ShiftDialog.deleteButtonKey), findsNothing);
    });

    testWidgets('gives back the shift it was opened with', (tester) async {
      final tomsTuesday = sampleContext().shifts.firstWhere(
        (shift) => shift.id == 's-tom',
      );
      final outcome = await openDialog(tester, ShiftDraft.of(tomsTuesday));

      await tester.tap(find.byKey(ShiftDialog.deleteButtonKey));
      await tester.pumpAndSettle();

      expect(
        outcome.choice,
        isA<DeleteShiftChoice>().having(
          (choice) => choice.shiftId,
          'shiftId',
          's-tom',
        ),
      );
    });
  });

  testWidgets('goes full screen on a phone', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: ShiftDialog(
          draft: _draft('tom', _monday),
          schedule: sampleContext(),
          rules: const RulesEngine.standard(),
        ),
      ),
    );

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byKey(ShiftDialog.saveButtonKey), findsOneWidget);
  });
}
