import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';

void main() {
  Future<void> pumpHeader(
    WidgetTester tester, {
    VoidCallback? onPrevious,
    VoidCallback? onNext,
    int? issueCount,
    VoidCallback? onIssuesPressed,
    double width = 1200,
  }) {
    // Wide by default: the header drops words on a phone.
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: WeekHeader(
            weekStart: DateTime(2026, 12, 14),
            onPrevious: onPrevious ?? () {},
            onNext: onNext ?? () {},
            issueCount: issueCount,
            onIssuesPressed: onIssuesPressed,
          ),
        ),
      ),
    );
  }

  testWidgets('shows the week number and its days', (tester) async {
    await pumpHeader(tester);

    expect(find.text('Week 51'), findsOneWidget);
    expect(find.text('14-20 December 2026'), findsOneWidget);
  });
  testWidgets('reports taps on the arrows', (tester) async {
    var previous = 0;
    var next = 0;

    await pumpHeader(
      tester,
      onPrevious: () => previous++,
      onNext: () => next++,
    );

    await tester.tap(find.byKey(WeekHeader.previousKey));
    await tester.tap(find.byKey(WeekHeader.nextKey));
    await tester.tap(find.byKey(WeekHeader.nextKey));

    expect((previous, next), (1, 2));
  });

  group('issues', () {
    testWidgets('are counted, with a warning icon', (tester) async {
      await pumpHeader(tester, issueCount: 3);

      expect(find.text('3 issues'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('say so quietly when there are none', (tester) async {
      await pumpHeader(tester, issueCount: 0);

      expect(find.text('No issues'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    });

    testWidgets('are not shown while the week loads', (tester) async {
      await pumpHeader(tester);

      expect(find.byKey(WeekHeader.issuesKey), findsNothing);
    });

    testWidgets('fit a phone: only the number, words in the tooltip', (
      tester,
    ) async {
      await pumpHeader(tester, issueCount: 3, width: 360);

      expect(find.text('3'), findsOneWidget);
      expect(find.byTooltip('3 issues'), findsOneWidget);
      expect(find.text('Schedule'), findsNothing);
    });

    testWidgets('report a tap', (tester) async {
      var taps = 0;
      await pumpHeader(tester, issueCount: 1, onIssuesPressed: () => taps++);

      await tester.tap(find.byKey(WeekHeader.issuesKey));

      expect(taps, 1);
    });
  });
}
