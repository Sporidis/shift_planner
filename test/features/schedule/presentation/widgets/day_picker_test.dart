import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_picker.dart';

DateTime _day(int day) => DateTime(2026, 12, 14 + day);

final List<DayChoice> _choices = [
  for (var day = 0; day < 7; day++)
    DayChoice(
      day: _day(day),
      workColor: day == 1 ? LocationColor.blue : null,
      isAbsent: day == 3,
      isClosed: day == 0,
      semanticLabel: 'Day $day',
    ),
];

void main() {
  Future<List<DateTime>> pumpPicker(WidgetTester tester) async {
    final picked = <DateTime>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: DayPicker(
              choices: _choices,
              day: _day(1),
              onChanged: picked.add,
            ),
          ),
        ),
      ),
    );
    return picked;
  }

  testWidgets('shows one button per day', (tester) async {
    await pumpPicker(tester);

    for (final choice in _choices) {
      expect(find.byKey(DayPicker.keyFor(choice.day)), findsOneWidget);
    }
    expect(find.text('14'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('gives back the day tapped', (tester) async {
    final picked = await pumpPicker(tester);

    await tester.tap(find.byKey(DayPicker.keyFor(_day(4))));

    expect(picked, [_day(4)]);
  });

  testWidgets('tells screen readers which day is chosen', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPicker(tester);

    expect(
      tester.getSemantics(find.byKey(DayPicker.keyFor(_day(1)))),
      isSemantics(label: 'Day 1', isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(find.byKey(DayPicker.keyFor(_day(2)))),
      isSemantics(label: 'Day 2', isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('fades the days the location is closed', (tester) async {
    await pumpPicker(tester);

    final opacity = tester.widget<Opacity>(
      find.descendant(
        of: find.byKey(DayPicker.keyFor(_day(0))),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, lessThan(1));
  });
}
