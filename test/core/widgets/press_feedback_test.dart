import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/widgets/press_feedback.dart';

void main() {
  const targetKey = Key('target');

  Future<void> pumpFeedback(
    WidgetTester tester, {
    bool enabled = true,
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Center(
            child: PressFeedback(
              enabled: enabled,
              // Paints, so a tap hits it: an empty SizedBox would let it
              // through, and the press would never arrive.
              child: const SizedBox(
                key: targetKey,
                width: 80,
                height: 24,
                child: ColoredBox(color: Colors.blue),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double scaleOf(WidgetTester tester) =>
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

  /// A mouse over the middle of it.
  Future<TestGesture> hover(WidgetTester tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byKey(targetKey)));
    await tester.pumpAndSettle();
    return mouse;
  }

  testWidgets('grows a little under the pointer', (tester) async {
    await pumpFeedback(tester);

    await hover(tester);

    expect(scaleOf(tester), PressFeedback.hoverScale);
  });

  testWidgets('squeezes while pressed and comes back after', (tester) async {
    await pumpFeedback(tester);
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(targetKey)),
    );
    await tester.pumpAndSettle();

    expect(scaleOf(tester), PressFeedback.pressScale);

    await finger.up();
    await tester.pumpAndSettle();

    expect(scaleOf(tester), 1);
  });

  testWidgets('stays still when it does nothing', (tester) async {
    await pumpFeedback(tester, enabled: false);

    await hover(tester);

    expect(scaleOf(tester), 1);
  });

  testWidgets('stays still with less motion', (tester) async {
    await pumpFeedback(tester, disableAnimations: true);

    await hover(tester);

    expect(scaleOf(tester), 1);
  });
}
