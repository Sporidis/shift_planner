import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_time_picker.dart';

const _seven = Duration(hours: 7);
const _thirteen = Duration(hours: 13);

/// [hours] and [minutes] as a slider value: minutes since midnight.
double _sliderValue(int hours, [int minutes = 0]) =>
    (hours * 60 + minutes).toDouble();

void main() {
  /// Shows the picker at [start]-[end], and keeps every change it gives
  /// back.
  Future<List<(Duration, Duration)>> pumpPicker(
    WidgetTester tester, {
    Duration start = _seven,
    Duration end = _thirteen,
  }) async {
    final changes = <(Duration, Duration)>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: ShiftTimePicker(
              start: start,
              end: end,
              length: end - start,
              onChanged: (start, end) => changes.add((start, end)),
            ),
          ),
        ),
      ),
    );
    return changes;
  }

  RangeSlider sliderOf(WidgetTester tester) =>
      tester.widget<RangeSlider>(find.byType(RangeSlider));

  testWidgets('shows the times and how long that makes', (tester) async {
    await pumpPicker(tester);

    expect(find.text('07:00 – 13:00'), findsOneWidget);
    expect(find.text('6 h'), findsOneWidget);
  });

  testWidgets('spans the day of the timeline, in half hours', (tester) async {
    await pumpPicker(tester);
    final slider = sliderOf(tester);

    expect(slider.min, _sliderValue(3));
    expect(slider.max, _sliderValue(22));
    expect(slider.divisions, 38);
    expect(find.text('03:00'), findsOneWidget);
    expect(find.text('22:00'), findsOneWidget);
  });

  testWidgets('puts the handles on the times', (tester) async {
    await pumpPicker(tester);

    expect(
      sliderOf(tester).values,
      RangeValues(_sliderValue(7), _sliderValue(13)),
    );
  });

  testWidgets('gives back the times the handles are moved to', (tester) async {
    final changes = await pumpPicker(tester);

    sliderOf(tester)
        .onChanged!(RangeValues(_sliderValue(8, 30), _sliderValue(15)));

    expect(changes, [
      (const Duration(hours: 8, minutes: 30), const Duration(hours: 15)),
    ]);
  });

  testWidgets('never lets the handles meet', (tester) async {
    final changes = await pumpPicker(tester);

    sliderOf(tester)
        .onChanged!(RangeValues(_sliderValue(13), _sliderValue(13)));

    expect(changes, isEmpty);
  });

  testWidgets('keeps a time outside the day on the slider', (tester) async {
    // A shift ending at 23:30 sits at the slider's right end.
    await pumpPicker(tester, end: const Duration(hours: 23, minutes: 30));

    expect(sliderOf(tester).values.end, _sliderValue(22));
    expect(find.text('07:00 – 23:30'), findsOneWidget);
  });

  testWidgets('reads each handle as a time to screen readers', (tester) async {
    await pumpPicker(tester);

    final formatter = sliderOf(tester).semanticFormatterCallback!;
    expect(formatter(_sliderValue(7, 30)), '07:30');
  });

  testWidgets('puts the end of a night shift at the slider end', (
    tester,
  ) async {
    await pumpPicker(
      tester,
      start: const Duration(hours: 21),
      end: const Duration(hours: 5),
    );

    expect(
      sliderOf(tester).values,
      RangeValues(_sliderValue(21), _sliderValue(22)),
    );
  });
}
