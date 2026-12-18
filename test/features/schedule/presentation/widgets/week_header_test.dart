import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';

void main() {
  Future<void> pumpHeader(
    WidgetTester tester, {
    VoidCallback? onPrevious,
    VoidCallback? onNext,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: WeekHeader(
            weekStart: DateTime(2026, 12, 14),
            onPrevious: onPrevious ?? () {},
            onNext: onNext ?? () {},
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
}
