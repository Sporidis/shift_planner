import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/widgets/content_switcher.dart';

void main() {
  Future<void> pumpSwitcher(
    WidgetTester tester,
    String state, {
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: ContentSwitcher(state: state, child: Text(state)),
        ),
      ),
    );
  }

  testWidgets('fades from one look to the next', (tester) async {
    await pumpSwitcher(tester, 'loading');

    await pumpSwitcher(tester, 'loaded');
    await tester.pump(AppMotion.medium ~/ 2);

    // Halfway: both show, one fading out, the other in.
    expect(find.text('loading'), findsOneWidget);
    expect(find.text('loaded'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('loading'), findsNothing);
    expect(find.text('loaded'), findsOneWidget);
  });

  testWidgets('switches at once with less motion', (tester) async {
    await pumpSwitcher(tester, 'loading', disableAnimations: true);

    await pumpSwitcher(tester, 'loaded', disableAnimations: true);
    await tester.pump();

    expect(find.text('loading'), findsNothing);
  });
}
