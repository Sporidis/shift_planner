import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/empty_week.dart';

void main() {
  Future<void> pumpEmptyWeek(
    WidgetTester tester, {
    DateTime? weekStart,
    VoidCallback? onNewShift,
    VoidCallback? onCopyLastWeek,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: EmptyWeek(
            // Monday of week 52 of 2026.
            weekStart: weekStart ?? DateTime(2026, 12, 21),
            onNewShift: onNewShift ?? () {},
            onCopyLastWeek: onCopyLastWeek,
          ),
        ),
      ),
    );
  }

  testWidgets('names the empty week', (tester) async {
    await pumpEmptyWeek(tester);

    expect(find.text('Week 52 is empty'), findsOneWidget);
  });

  group('with a week to copy', () {
    testWidgets('offers to copy last week', (tester) async {
      await pumpEmptyWeek(tester, onCopyLastWeek: () {});

      expect(find.text('Copy week 51'), findsOneWidget);
    });

    testWidgets('copies when asked', (tester) async {
      var copies = 0;
      await pumpEmptyWeek(tester, onCopyLastWeek: () => copies++);

      await tester.tap(find.byKey(EmptyWeek.copyButtonKey));

      expect(copies, 1);
    });

    testWidgets('makes copying the main action', (tester) async {
      await pumpEmptyWeek(tester, onCopyLastWeek: () {});

      expect(
        tester.widget(find.byKey(EmptyWeek.copyButtonKey)),
        isA<FilledButton>(),
      );
      expect(
        tester.widget(find.byKey(EmptyWeek.newShiftButtonKey)),
        isA<OutlinedButton>(),
      );
    });

    testWidgets('counts back past a new year', (tester) async {
      // Monday 4 January 2027 is week 1; the week before is 53 of 2026.
      await pumpEmptyWeek(
        tester,
        weekStart: DateTime(2027, 1, 4),
        onCopyLastWeek: () {},
      );

      expect(find.text('Week 1 is empty'), findsOneWidget);
      expect(find.text('Copy week 53'), findsOneWidget);
    });
  });

  group('with nothing to copy', () {
    testWidgets('leaves the copy button out', (tester) async {
      await pumpEmptyWeek(tester);

      expect(find.byKey(EmptyWeek.copyButtonKey), findsNothing);
    });

    testWidgets('makes a new shift the main action', (tester) async {
      await pumpEmptyWeek(tester);

      expect(
        tester.widget(find.byKey(EmptyWeek.newShiftButtonKey)),
        isA<FilledButton>(),
      );
    });
  });

  testWidgets('starts a new shift when asked', (tester) async {
    var newShifts = 0;
    await pumpEmptyWeek(tester, onNewShift: () => newShifts++);

    await tester.tap(find.byKey(EmptyWeek.newShiftButtonKey));

    expect(newShifts, 1);
  });

  testWidgets('marks the title as a heading', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpEmptyWeek(tester);

    expect(
      tester.getSemantics(find.text('Week 52 is empty')),
      matchesSemantics(label: 'Week 52 is empty', isHeader: true),
    );
    semantics.dispose();
  });
}
