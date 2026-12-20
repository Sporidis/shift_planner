import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_preview.dart';

final _day = DateTime(2026, 12, 15);

/// 190 px for the 19 hours of the axis: 10 px per hour.
const _width = 190.0;

void main() {
  Future<void> pumpPreview(
    WidgetTester tester, {
    int from = 7,
    int to = 15,
    bool isBlocked = false,
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: _width,
                child: ShiftPreview(
                  day: _day,
                  start: _day.add(Duration(hours: from)),
                  end: _day.add(Duration(hours: to)),
                  color: LocationColor.blue,
                  isBlocked: isBlocked,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder bar() => find.descendant(
    of: find.byType(ShiftPreview),
    matching: find.byType(AnimatedContainer),
  );

  /// How far the bar is from the left of the track.
  double barLeft(WidgetTester tester) =>
      tester.getRect(bar()).left -
      tester.getRect(find.byType(ShiftPreview)).left;

  Color? barColor(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: bar(), matching: find.byType(DecoratedBox)),
    );
    return (box.decoration as BoxDecoration).color;
  }

  testWidgets('puts the shift at its hours: 07–15 is 40 px in, 80 wide', (
    tester,
  ) async {
    await pumpPreview(tester);

    expect(barLeft(tester), closeTo(40, 0.5));
    expect(tester.getSize(bar()).width, closeTo(80, 0.5));
  });

  testWidgets('has the location color', (tester) async {
    await pumpPreview(tester);
    final tokens = AppTokens.of(tester.element(find.byType(ShiftPreview)));

    expect(barColor(tester), tokens.location(LocationColor.blue).dot);
  });

  testWidgets('turns the error color when blocked', (tester) async {
    await pumpPreview(tester, isBlocked: true);
    await tester.pumpAndSettle();
    final scheme = Theme.of(tester.element(find.byType(ShiftPreview)))
        .colorScheme;

    expect(barColor(tester), scheme.error);
  });

  testWidgets('slides to new times', (tester) async {
    await pumpPreview(tester);

    await pumpPreview(tester, from: 9, to: 17);
    await tester.pump(AppMotion.medium ~/ 2);
    expect(barLeft(tester), inExclusiveRange(40, 60));

    await tester.pumpAndSettle();
    expect(barLeft(tester), closeTo(60, 0.5));
  });

  testWidgets('jumps instead of sliding with animations turned off', (
    tester,
  ) async {
    await pumpPreview(tester, disableAnimations: true);

    await pumpPreview(tester, from: 9, to: 17, disableAnimations: true);
    await tester.pump();

    expect(barLeft(tester), closeTo(60, 0.5));
  });
}
