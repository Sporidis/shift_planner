import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/use_cases/delete_shift.dart';
import 'package:shift_planner/features/schedule/domain/use_cases/save_shift.dart';
import 'package:shift_planner/features/schedule/presentation/providers/delete_shift_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/save_shift_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/schedule_context_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_page.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/empty_week.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/flash_highlight.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/issues_panel.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_dialog.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';

import '../../../helpers/recording_shift_repository.dart';
import '../../../helpers/sample_week_grid.dart';

void main() {
  /// Shows the page, with [loadGrid] in place of the real week grid and
  /// [extraOverrides] for what the shift dialog needs.
  Future<void> pumpPage(
    WidgetTester tester,
    FutureOr<WeekGrid> Function() loadGrid, {
    List<Override> extraOverrides = const [],
    double width = 1200,
  }) {
    tester.view
      ..physicalSize = Size(width, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer.test(
      overrides: [
        weekGridProvider.overrideWith((ref) => loadGrid()),
        ...extraOverrides,
      ],
      // Fail once and stay failed: Riverpod would otherwise retry later,
      // after the test has ended.
      retry: (_, _) => null,
    );
    return tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildTheme(AppTheme.light),
          home: const Scaffold(body: SchedulePage()),
        ),
      ),
    );
  }

  testWidgets("shows the timeline's skeleton while the week loads", (
    tester,
  ) async {
    // A future that never completes: the week stays loading.
    await pumpPage(tester, () => Completer<WeekGrid>().future);

    expect(find.byType(WeekHeader), findsOneWidget);
    expect(find.byType(WeekTimelineSkeleton), findsOneWidget);
  });

  testWidgets('shows the timeline for a planned week', (tester) async {
    await pumpPage(tester, sampleWeekGrid);
    await tester.pumpAndSettle();

    expect(find.byType(WeekTimeline), findsOneWidget);
    expect(find.byType(EmptyWeek), findsNothing);
  });

  testWidgets('counts the issues of the week in the header', (tester) async {
    await pumpPage(tester, sampleWeekGrid);
    await tester.pumpAndSettle();

    // The sample week has one: Lien, a student, works on a weekday.
    expect(find.text('1 issue'), findsOneWidget);
  });

  group('the issues', () {
    const lienOnWednesday =
        'Lien is a student and normally works weekends only.';

    testWidgets('are listed beside the week', (tester) async {
      await pumpPage(tester, sampleWeekGrid);
      await tester.pumpAndSettle();

      expect(find.byType(IssuesPanel), findsOneWidget);
      expect(find.text(lienOnWednesday), findsOneWidget);
    });

    testWidgets('close and open again from the header', (tester) async {
      await pumpPage(tester, sampleWeekGrid);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(WeekHeader.issuesKey));
      await tester.pump();
      expect(find.byType(IssuesPanel), findsNothing);

      await tester.tap(find.byKey(WeekHeader.issuesKey));
      await tester.pump();
      expect(find.byType(IssuesPanel), findsOneWidget);
    });

    testWidgets('point out the tapped one in the week', (tester) async {
      await pumpPage(tester, sampleWeekGrid);
      await tester.pumpAndSettle();
      expect(find.byType(FlashHighlight), findsNothing);

      await tester.tap(find.text(lienOnWednesday));
      await tester.pump();

      // The bar puts the flash around its own content: it is inside.
      expect(
        find.descendant(
          of: find.byType(ShiftBar),
          matching: find.byType(FlashHighlight),
        ),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('are not beside an empty week', (tester) async {
      await pumpPage(tester, emptyWeekGrid);
      await tester.pumpAndSettle();

      expect(find.byType(IssuesPanel), findsNothing);
    });

    testWidgets('open in a bottom sheet on a phone', (tester) async {
      // An empty week with one gap: the timeline isn't made for phones
      // yet (#46), this test is about the sheet.
      WeekGrid emptyWeekWithAGap() => buildWeekGrid(
        ScheduleContext(
          weekStart: sampleMonday,
          locations: sampleContext().locations,
          people: sampleContext().people,
        ),
        [
          RuleViolation(
            rule: RuleId.noSellerCoverage,
            severity: Severity.warn,
            locationId: 'gent',
            date: sampleMonday.add(const Duration(days: 5)),
          ),
        ],
      );
      await pumpPage(tester, emptyWeekWithAGap, width: 400);
      await tester.pumpAndSettle();
      expect(find.byType(IssuesPanel), findsNothing);

      await tester.tap(find.byKey(WeekHeader.issuesKey));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Sat 19 · Gent'), findsOneWidget);
    });
  });

  testWidgets('shows the empty state for a week without shifts', (
    tester,
  ) async {
    await pumpPage(tester, emptyWeekGrid);
    await tester.pumpAndSettle();

    expect(find.byType(EmptyWeek), findsOneWidget);
    expect(find.byType(WeekTimeline), findsNothing);
  });

  testWidgets('offers to try again when the week cannot load', (tester) async {
    await pumpPage(tester, () => throw Exception('no database'));
    await tester.pumpAndSettle();

    expect(find.text("This week couldn't be loaded."), findsOneWidget);

    // Reloads the database providers; this fake week still fails.
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("This week couldn't be loaded."), findsOneWidget);
  });

  late RecordingShiftRepository repository;

  /// The page for [loadGrid] in the sample week, with the sample week's
  /// people and shifts, and a repository that writes down what is saved.
  Future<void> pumpPlanningPage(
    WidgetTester tester,
    FutureOr<WeekGrid> Function() loadGrid,
  ) async {
    repository = RecordingShiftRepository();
    await pumpPage(
      tester,
      loadGrid,
      extraOverrides: [
        scheduleContextProvider.overrideWith((ref) async => sampleContext()),
        saveShiftProvider.overrideWithValue(
          SaveShift(repository: repository, newId: () => 'new-id'),
        ),
        deleteShiftProvider.overrideWithValue(
          DeleteShift(repository: repository),
        ),
      ],
    );
    // The page starts at this week; the test needs the sample week, or
    // what it checks would depend on today's date.
    ProviderScope.containerOf(tester.element(find.byType(SchedulePage)))
        .read(selectedWeekProvider.notifier)
        .show(sampleMonday);
    await tester.pumpAndSettle();
  }

  group('a new shift', () {
    Future<void> openDialog(WidgetTester tester) async {
      await pumpPlanningPage(tester, emptyWeekGrid);
      await tester.tap(find.byKey(EmptyWeek.newShiftButtonKey));
      await tester.pumpAndSettle();
    }

    testWidgets('opens the shift dialog', (tester) async {
      await openDialog(tester);

      expect(find.byType(ShiftDialog), findsOneWidget);
    });

    testWidgets('is saved, and the page says so', (tester) async {
      await openDialog(tester);

      await tester.tap(find.byKey(ShiftDialog.saveButtonKey));
      await tester.pumpAndSettle();

      expect(repository.saved.single.id, 'new-id');
      expect(
        find.text('Added Lien on Monday 14, 07:00-13:00.'),
        findsOneWidget,
      );
    });

    testWidgets('is not saved when the dialog is cancelled', (tester) async {
      await openDialog(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.saved, isEmpty);
    });
  });

  group('an existing shift', () {
    Future<void> openFirstShift(WidgetTester tester) async {
      await pumpPlanningPage(tester, sampleWeekGrid);
      await tester.tap(find.byType(ShiftBar).first);
      await tester.pumpAndSettle();
    }

    testWidgets('opens in the shift dialog when tapped', (tester) async {
      await openFirstShift(tester);

      expect(find.text('Edit shift'), findsOneWidget);
    });

    testWidgets('is saved under its own id', (tester) async {
      await openFirstShift(tester);

      await tester.tap(find.byKey(ShiftDialog.saveButtonKey));
      await tester.pumpAndSettle();

      expect(repository.saved.single.id, isNot('new-id'));
      expect(find.textContaining('is now'), findsOneWidget);
    });

    testWidgets('is deleted, and the page says which', (tester) async {
      await openFirstShift(tester);

      await tester.tap(find.byKey(ShiftDialog.deleteButtonKey));
      await tester.pumpAndSettle();

      expect(repository.deleted, hasLength(1));
      expect(find.textContaining('Deleted'), findsOneWidget);
    });

    testWidgets('comes back unchanged after Undo', (tester) async {
      await openFirstShift(tester);
      await tester.tap(find.byKey(ShiftDialog.deleteButtonKey));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      final restoredShift = repository.saved.single;
      expect(restoredShift.id, repository.deleted.single);
      expect(
        restoredShift,
        sampleContext().shifts.firstWhere(
          (shift) => shift.id == restoredShift.id,
        ),
      );
    });
  });
}
