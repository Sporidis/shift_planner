import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/widgets/pill_switch.dart';

enum _Fruit { apple, pear }

void main() {
  Future<void> pumpSwitch(
    WidgetTester tester, {
    _Fruit selected = _Fruit.apple,
    void Function(_Fruit fruit)? onSelected,
    PillEmphasis emphasis = PillEmphasis.lifted,
    bool fillWidth = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: Align(
              alignment: Alignment.topLeft,
              child: PillSwitch<_Fruit>(
                options: const [(_Fruit.apple, 'Apple'), (_Fruit.pear, 'Pear')],
                selected: selected,
                onSelected: onSelected ?? (_) {},
                emphasis: emphasis,
                fillWidth: fillWidth,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The fill behind the option labelled [label].
  Color? fillOf(WidgetTester tester, String label) {
    final container = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.text(label),
        matching: find.byType(AnimatedContainer),
      ),
    );
    return (container.decoration as BoxDecoration?)?.color;
  }

  testWidgets('shows every option', (tester) async {
    await pumpSwitch(tester);

    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Pear'), findsOneWidget);
  });

  testWidgets('reports the option tapped', (tester) async {
    _Fruit? picked;
    await pumpSwitch(tester, onSelected: (fruit) => picked = fruit);

    await tester.tap(find.text('Pear'));

    expect(picked, _Fruit.pear);
  });

  testWidgets('lifts the chosen option, white', (tester) async {
    await pumpSwitch(tester);
    final colors = Theme.of(tester.element(find.text('Apple'))).colorScheme;

    expect(fillOf(tester, 'Apple'), colors.surface);
    expect(fillOf(tester, 'Pear'), isNull);
  });

  testWidgets('or makes it dark, with the ink emphasis', (tester) async {
    await pumpSwitch(tester, emphasis: PillEmphasis.ink);
    final colors = Theme.of(tester.element(find.text('Apple'))).colorScheme;

    expect(fillOf(tester, 'Apple'), colors.primary);
  });

  testWidgets('can spread its options over the whole width', (tester) async {
    await pumpSwitch(tester, fillWidth: true);

    expect(tester.getSize(find.byType(PillSwitch<_Fruit>)).width, 300);
    // Both as wide, though "Apple" is longer than "Pear".
    expect(
      tester.getSize(
        find.ancestor(of: find.text('Apple'), matching: find.byType(InkWell)),
      ),
      tester.getSize(
        find.ancestor(of: find.text('Pear'), matching: find.byType(InkWell)),
      ),
    );
  });
}
