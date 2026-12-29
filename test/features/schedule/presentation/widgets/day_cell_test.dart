import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_cell.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';

/// Tuesday 15 December 2026, at midnight.
final _day = DateTime(2026, 12, 15);

/// 190 px for the 19 hours of the axis: 10 px per hour, easy to check.
const _width = 190.0;

/// A bar on [_day] from [from] to [to] o'clock.
ShiftBar _bar(int from, int to) => ShiftBar(
  start: _day.add(Duration(hours: from)),
  end: _day.add(Duration(hours: to)),
  color: LocationColor.blue,
  locationName: 'Gent',
);

void main() {
  Future<void> pumpCell(
    WidgetTester tester, {
    List<ShiftBar> shifts = const [],
    String? absenceLabel,
    VoidCallback? onAdd,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: _width,
              child: DayCell(
                day: _day,
                shifts: shifts,
                absenceLabel: absenceLabel,
                onAdd: onAdd,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Where the bar sits, measured from the cell's left edge.
  ({double left, double width}) barPlacement(WidgetTester tester) {
    final cell = tester.getRect(find.byType(DayCell));
    final bar = tester.getRect(find.byType(ShiftBar));
    return (left: bar.left - cell.left, width: bar.width);
  }

  /// Compares with half a pixel of room: 4 / 19 × 190 is 40 on paper, but
  /// not always exactly 40.0 in floating point.
  void expectPlacement(WidgetTester tester, double left, double width) {
    final placement = barPlacement(tester);
    expect(placement.left, closeTo(left, 0.5));
    expect(placement.width, closeTo(width, 0.5));
  }

  group('a shift', () {
    testWidgets('sits at its hours: 07–15 is 40 px in, 80 px wide', (
      tester,
    ) async {
      await pumpCell(tester, shifts: [_bar(7, 15)]);

      expectPlacement(tester, 40, 80);
    });

    testWidgets('is never narrower than its label needs', (tester) async {
      await pumpCell(tester, shifts: [_bar(7, 9)]);

      expectPlacement(tester, 40, DayCell.minBarWidth);
    });

    testWidgets('slides left instead of past the end of the day', (
      tester,
    ) async {
      await pumpCell(tester, shifts: [_bar(20, 23)]);
      final (:left, :width) = barPlacement(tester);

      expect(left + width, closeTo(_width, 0.5));
    });

    testWidgets('starting before 03:00 begins at the left edge', (
      tester,
    ) async {
      await pumpCell(tester, shifts: [_bar(1, 9)]);

      expectPlacement(tester, 0, 60);
    });
  });

  group('a new shift', () {
    ShiftBar keyed(String id, int from, int to) => ShiftBar(
      key: ValueKey(id),
      start: _day.add(Duration(hours: from)),
      end: _day.add(Duration(hours: to)),
      color: LocationColor.blue,
      locationName: 'Gent',
    );

    /// How far the bar with [id] has faded in. The bar itself: its
    /// Positioned carries the same key, but sits above the fade.
    double opacityOf(WidgetTester tester, String id) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byWidgetPredicate(
                  (widget) => widget is ShiftBar && widget.key == ValueKey(id),
                ),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testWidgets('fades in', (tester) async {
      await pumpCell(tester, shifts: [keyed('early', 4, 8)]);

      expect(opacityOf(tester, 'early'), 0);

      await tester.pumpAndSettle();

      expect(opacityOf(tester, 'early'), 1);
    });

    testWidgets('fades in while the shifts already there stay', (tester) async {
      await pumpCell(tester, shifts: [keyed('early', 4, 8)]);
      await tester.pumpAndSettle();

      await pumpCell(
        tester,
        shifts: [keyed('early', 4, 8), keyed('late', 14, 20)],
      );

      expect(opacityOf(tester, 'early'), 1);
      expect(opacityOf(tester, 'late'), 0);
    });
  });

  group('an absence', () {
    testWidgets('shows its reason', (tester) async {
      await pumpCell(tester, absenceLabel: 'Exam');

      expect(find.text('Exam'), findsOneWidget);
    });

    testWidgets('leaves no room to add a shift', (tester) async {
      await pumpCell(tester, absenceLabel: 'Exam', onAdd: () {});

      expect(find.byIcon(Icons.add), findsNothing);
    });

    testWidgets('still shows a shift planned during it', (tester) async {
      await pumpCell(tester, absenceLabel: 'Exam', shifts: [_bar(7, 15)]);

      expect(find.text('Exam'), findsOneWidget);
      expect(find.byType(ShiftBar), findsOneWidget);
    });
  });

  group('the add button', () {
    testWidgets('calls onAdd when tapped', (tester) async {
      var added = 0;
      await pumpCell(tester, onAdd: () => added++);

      await tester.tap(find.byType(DayCell));

      expect(added, 1);
    });

    testWidgets('is not there on a day with a shift', (tester) async {
      await pumpCell(tester, shifts: [_bar(7, 15)], onAdd: () {});

      expect(find.byIcon(Icons.add), findsNothing);
    });

    testWidgets('is not there without onAdd', (tester) async {
      await pumpCell(tester);

      expect(find.byIcon(Icons.add), findsNothing);
    });

    testWidgets('only shows on hover', (tester) async {
      await pumpCell(tester, onAdd: () {});
      double opacity() =>
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
      expect(opacity(), 0);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.byType(DayCell)));
      await tester.pumpAndSettle();

      expect(opacity(), 1);
    });

    testWidgets('has a label for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCell(tester, onAdd: () {});

      expect(find.bySemanticsLabel('Add a shift'), findsOneWidget);
      semantics.dispose();
    });
  });
}
