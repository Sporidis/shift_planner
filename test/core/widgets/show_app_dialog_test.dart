import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/widgets/show_app_dialog.dart';

void main() {
  /// Opens a dialog saying "Hello" in a window [width] pixels wide.
  Future<void> openAt(
    WidgetTester tester,
    double width, {
    bool disableAnimations = false,
  }) async {
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppDialog<void>(
                context,
                builder: (_) => const Dialog(child: Text('Hello')),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
  }

  /// The dialog's own transition of type [T], not the page's.
  T transitionOf<T extends Widget>(WidgetTester tester) => tester.widget<T>(
    find.ancestor(of: find.text('Hello'), matching: find.byType(T)).first,
  );

  testWidgets('grows and fades in on a wide screen', (tester) async {
    await openAt(tester, 1200);
    await tester.pump(AppMotion.slow ~/ 3);

    final scale = transitionOf<ScaleTransition>(tester).scale.value;
    expect(scale, greaterThan(0.96));
    expect(scale, lessThan(1));
    expect(transitionOf<FadeTransition>(tester).opacity.value, lessThan(1));

    await tester.pumpAndSettle();

    expect(transitionOf<ScaleTransition>(tester).scale.value, 1);
  });

  testWidgets('slides up from the bottom on a phone', (tester) async {
    await openAt(tester, 400);
    await tester.pump(AppMotion.page ~/ 3);

    final position = transitionOf<SlideTransition>(tester).position.value;
    expect(position.dy, greaterThan(0));

    await tester.pumpAndSettle();

    expect(transitionOf<SlideTransition>(tester).position.value, Offset.zero);
  });

  testWidgets('closes when tapped beside it', (tester) async {
    await openAt(tester, 1200);
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Hello'), findsNothing);
  });

  testWidgets('is open at once with less motion', (tester) async {
    await openAt(tester, 1200, disableAnimations: true);
    await tester.pump();

    expect(transitionOf<ScaleTransition>(tester).scale.value, 1);
  });
}
