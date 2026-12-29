import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/widgets/appear_in.dart';

void main() {
  Future<void> pumpRows(
    WidgetTester tester, {
    List<String> labels = const ['First', 'Fourth'],
    List<int> indexes = const [0, 3],
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Column(
            children: [
              for (final (i, label) in labels.indexed)
                AppearIn(
                  key: ValueKey(label),
                  index: indexes[i],
                  child: Text(label),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// How far [label] has faded in, from 0 to 1.
  double opacityOf(WidgetTester tester, String label) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.text(label),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  testWidgets('starts hidden and comes in', (tester) async {
    await pumpRows(tester);

    expect(opacityOf(tester, 'First'), 0);

    await tester.pumpAndSettle();

    expect(opacityOf(tester, 'First'), 1);
    expect(opacityOf(tester, 'Fourth'), 1);
  });

  testWidgets('lets a later row wait its turn', (tester) async {
    await pumpRows(tester);

    await tester.pump(AppMotion.stagger * 2);

    expect(opacityOf(tester, 'First'), greaterThan(0));
    expect(opacityOf(tester, 'Fourth'), 0);
  });

  testWidgets("doesn't play again on a rebuild", (tester) async {
    await pumpRows(tester);
    await tester.pumpAndSettle();

    await pumpRows(tester);
    await tester.pump();

    expect(opacityOf(tester, 'First'), 1);
  });

  testWidgets('is there at once with less motion', (tester) async {
    await pumpRows(tester, disableAnimations: true);
    await tester.pump();

    expect(opacityOf(tester, 'First'), 1);
    expect(opacityOf(tester, 'Fourth'), 1);
  });
}
