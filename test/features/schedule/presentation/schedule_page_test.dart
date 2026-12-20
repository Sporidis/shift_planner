import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_page.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/empty_week.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';

import '../../../helpers/sample_week_grid.dart';

void main() {
  /// Shows the page, with [loadGrid] in place of the real week grid.
  Future<void> pumpPage(
    WidgetTester tester,
    FutureOr<WeekGrid> Function() loadGrid,
  ) {
    final container = ProviderContainer.test(
      overrides: [weekGridProvider.overrideWith((ref) => loadGrid())],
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

  testWidgets('shows a spinner while the week loads', (tester) async {
    // A future that never completes: the week stays loading.
    await pumpPage(tester, () => Completer<WeekGrid>().future);

    expect(find.byType(WeekHeader), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the timeline for a planned week', (tester) async {
    await pumpPage(tester, sampleWeekGrid);
    await tester.pumpAndSettle();

    expect(find.byType(WeekTimeline), findsOneWidget);
    expect(find.byType(EmptyWeek), findsNothing);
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

  testWidgets('says the shift dialog is still to come', (tester) async {
    await pumpPage(tester, sampleWeekGrid);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ShiftBar).first);
    await tester.pump();

    expect(
      find.text('The shift dialog comes in the next step.'),
      findsOneWidget,
    );
  });
}
