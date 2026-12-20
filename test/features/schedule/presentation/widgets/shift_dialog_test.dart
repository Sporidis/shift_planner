import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_dialog.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_preview.dart';

import '../../../../helpers/sample_week_grid.dart';

/// [day] days after the sample Monday, at midnight.
DateTime _day(int day) =>
    DateTime(sampleMonday.year, sampleMonday.month, sampleMonday.day + day);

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
  ShiftDraft? draft;
  bool closed = false;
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
                  ..draft = await showShiftDialog(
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

  /// Opens the dropdown showing [current] and picks [choice] in it.
  Future<void> pick(WidgetTester tester, String current, String choice) async {
    await tester.tap(find.text(current));
    await tester.pumpAndSettle();
    // The open menu shows its items on top of the field: take the last.
    await tester.tap(find.text(choice).last);
    await tester.pumpAndSettle();
  }

  FilledButton saveButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(ShiftDialog.saveButtonKey));

  testWidgets('shows the draft it starts with', (tester) async {
    await openDialog(tester, _draft('tom', _monday));

    expect(find.text('Tom Peeters'), findsOneWidget);
    expect(find.text('Monday 14 December'), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget);
    expect(find.text('13:00'), findsOneWidget);
    expect(find.text('6 h'), findsOneWidget);
  });

  group('saving', () {
    testWidgets('gives the draft back when no rule is broken', (tester) async {
      final outcome = await openDialog(tester, _draft('tom', _monday));

      expect(find.text('Save'), findsOneWidget);
      await tester.tap(find.byKey(ShiftDialog.saveButtonKey));
      await tester.pumpAndSettle();

      expect(outcome.draft, _draft('tom', _monday));
      expect(find.byType(ShiftDialog), findsNothing);
    });

    testWidgets('is allowed with a warning, and says so', (tester) async {
      // Lien is a student: a weekday is a warning, not a block.
      await openDialog(tester, _draft('lien', _thursday));

      expect(find.text('Save anyway'), findsOneWidget);
      expect(find.text(ruleMessage(RuleId.studentWeekday)), findsOneWidget);
      expect(saveButton(tester).onPressed, isNotNull);
    });

    testWidgets('is blocked by a blocking rule, which it names', (
      tester,
    ) async {
      // Tom already works Tuesday 07:00–15:00: this overlaps.
      await openDialog(tester, _draft('tom', _tuesday));

      expect(find.text("Can't save"), findsOneWidget);
      expect(find.text(ruleMessage(RuleId.overlap)), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      expect(
        tester.widget<ShiftPreview>(find.byType(ShiftPreview)).isBlocked,
        isTrue,
      );
    });
  });

  testWidgets('checks again while it is filled in', (tester) async {
    await openDialog(tester, _draft('tom', _tuesday));
    expect(find.text("Can't save"), findsOneWidget);

    await pick(tester, 'Tuesday 15 December', 'Monday 14 December');

    expect(find.text('Save'), findsOneWidget);
    expect(find.text(ruleMessage(RuleId.overlap)), findsNothing);
  });

  testWidgets('moves a baker to the bakehouse', (tester) async {
    await openDialog(tester, _draft('tom', _monday));

    await pick(tester, 'Tom Peeters', 'Pieter Peeters · baker');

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
    expect(outcome.draft, isNull);
  });
}
