import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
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
    bool disableAnimations = false,
    double textScale = 1,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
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

  final pill = find.byKey(PillSwitch.pillKey);

  /// Where the option labelled [label] is, tap area and all.
  Rect optionRect(WidgetTester tester, String label) => tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
  );

  /// The pill's color.
  Color? pillColor(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: pill, matching: find.byType(DecoratedBox)),
    );
    return (box.decoration as BoxDecoration).color;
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

  testWidgets('puts a white pill behind the chosen option', (tester) async {
    await pumpSwitch(tester);
    final colors = Theme.of(tester.element(find.text('Apple'))).colorScheme;

    expect(pillColor(tester), colors.surface);
    expect(tester.getRect(pill), optionRect(tester, 'Apple'));
  });

  testWidgets('or a dark one, with the ink emphasis', (tester) async {
    await pumpSwitch(tester, emphasis: PillEmphasis.ink);
    final colors = Theme.of(tester.element(find.text('Apple'))).colorScheme;

    expect(pillColor(tester), colors.primary);
  });

  testWidgets('stretches the pill to a newly chosen option', (tester) async {
    await pumpSwitch(tester);
    final apple = optionRect(tester, 'Apple');

    await pumpSwitch(tester, selected: _Fruit.pear);
    await tester.pump(AppMotion.page ~/ 4);
    final pear = optionRect(tester, 'Pear');
    final stretched = tester.getRect(pill);

    // The front edge is on its way, the back edge barely: wider than
    // either option, reaching into both.
    expect(stretched.right, greaterThan(apple.right));
    expect(stretched.left, lessThan(pear.left));
    expect(stretched.width, greaterThan(apple.width));

    await tester.pumpAndSettle();

    expect(tester.getRect(pill), pear);
  });

  testWidgets('springs its back edge a little past the new option', (
    tester,
  ) async {
    await pumpSwitch(tester);

    await pumpSwitch(tester, selected: _Fruit.pear);
    final pearLeft = optionRect(tester, 'Pear').left;
    var furthest = double.negativeInfinity;
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(AppMotion.page ~/ 30);
      final left = tester.getRect(pill).left;
      if (left > furthest) furthest = left;
    }

    await tester.pumpAndSettle();

    expect(furthest, greaterThan(pearLeft));
    expect(tester.getRect(pill).left, pearLeft);
  });

  testWidgets('puts it there at once with less motion', (tester) async {
    await pumpSwitch(tester, disableAnimations: true);

    await pumpSwitch(tester, selected: _Fruit.pear, disableAnimations: true);
    await tester.pump();

    expect(tester.getRect(pill), optionRect(tester, 'Pear'));
  });

  testWidgets('fits its labels at a larger text size', (tester) async {
    await pumpSwitch(tester, textScale: 1.5);

    expect(tester.takeException(), isNull);
    expect(
      optionRect(tester, 'Apple').width,
      greaterThan(tester.getSize(find.text('Apple')).width),
    );
  });

  testWidgets('can spread its options over the whole width', (tester) async {
    await pumpSwitch(tester, fillWidth: true);

    expect(tester.getSize(find.byType(PillSwitch<_Fruit>)).width, 300);
    // Both as wide, though "Apple" is longer than "Pear".
    expect(optionRect(tester, 'Apple').size, optionRect(tester, 'Pear').size);
  });
}
