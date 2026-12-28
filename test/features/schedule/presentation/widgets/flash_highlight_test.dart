import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/flash_highlight.dart';

void main() {
  Future<void> pumpFlash(WidgetTester tester, {bool reduceMotion = false}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: const Scaffold(
            body: Center(child: FlashHighlight(child: Text('Tom'))),
          ),
        ),
      ),
    );
  }

  /// How strongly the ring around the child shows: 0 is gone.
  double ringOpacity(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(find.byKey(FlashHighlight.ringKey));
    final border = (box.decoration as BoxDecoration).border! as Border;
    return border.top.color.a;
  }

  testWidgets('pulses a ring, and leaves none once done', (tester) async {
    await pumpFlash(tester);

    // A fifth in: the first pulse at its brightest.
    await tester.pump(FlashHighlight.duration * 0.2);
    expect(ringOpacity(tester), closeTo(1, 0.01));

    await tester.pumpAndSettle();
    expect(ringOpacity(tester), 0);
  });

  testWidgets('holds the ring a moment after pulsing', (tester) async {
    await pumpFlash(tester);

    await tester.pump(FlashHighlight.duration * 0.75);
    expect(ringOpacity(tester), 1);
    await tester.pumpAndSettle();
  });

  /// How much bigger than normal the child is drawn.
  double scaleOf(WidgetTester tester) => tester
      .widget<Transform>(
        find
            .descendant(
              of: find.byType(FlashHighlight),
              matching: find.byType(Transform),
            )
            .first,
      )
      .transform
      .getMaxScaleOnAxis();

  testWidgets('grows a little while it shows', (tester) async {
    await pumpFlash(tester);

    await tester.pump(FlashHighlight.duration * 0.75);
    expect(scaleOf(tester), greaterThan(1));
    await tester.pumpAndSettle();
  });

  testWidgets('does not grow with less motion', (tester) async {
    await pumpFlash(tester, reduceMotion: true);

    await tester.pump(FlashHighlight.duration * 0.75);
    expect(scaleOf(tester), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('keeps the ring steady with less motion', (tester) async {
    await pumpFlash(tester, reduceMotion: true);

    // Where a pulse would be at its faintest, the ring still shows.
    await tester.pump(FlashHighlight.duration * 0.5);
    expect(ringOpacity(tester), 1);

    await tester.pumpAndSettle();
    expect(ringOpacity(tester), 0);
  });

  group('lifted', () {
    Future<void> pumpLifted(WidgetTester tester) {
      return tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(AppTheme.light),
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 120,
                height: 40,
                child: FlashHighlight(
                  style: FlashStyle.lifted,
                  child: Text('Mon 14'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('pops a copy on the top layer while it shows', (tester) async {
      await pumpLifted(tester);
      await tester.pump(FlashHighlight.duration * 0.2);

      // The child where it is, and its popped copy above everything.
      expect(find.text('Mon 14'), findsNWidgets(2));
      expect(find.byKey(FlashHighlight.ringKey), findsOneWidget);
    });

    testWidgets('takes the copy away once done', (tester) async {
      await pumpLifted(tester);
      await tester.pumpAndSettle();

      expect(find.text('Mon 14'), findsOneWidget);
      expect(find.byKey(FlashHighlight.ringKey), findsNothing);
    });
  });
}
