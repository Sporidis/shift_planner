import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/day_strip.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_strip_view.dart';

DateTime _at(int hour) => DateTime(2026, 12, 15, hour);

StripBar _bar(int from, int to, StripBarKind kind, {int lane = 0}) => StripBar(
  start: _at(from),
  end: _at(to),
  color: LocationColor.blue,
  kind: kind,
  lane: lane,
);

final _strip = DayStrip(
  day: DateTime(2026, 12, 15),
  locationName: 'Gent',
  openingHours: (
    opensAt: const Duration(hours: 7),
    closesAt: const Duration(hours: 18),
  ),
  rows: [
    StripRow(
      name: 'Tom',
      isDraftPerson: true,
      semanticLabel: 'Tom: new shift 07:00 to 13:00',
      bars: [
        _bar(7, 15, StripBarKind.conflicting),
        _bar(7, 13, StripBarKind.blockedDraft, lane: 1),
      ],
    ),
    StripRow(
      name: 'Lien',
      semanticLabel: 'Lien: 12:00 to 18:00',
      bars: [_bar(12, 18, StripBarKind.existing)],
    ),
  ],
);

void main() {
  Future<void> pumpStrip(WidgetTester tester, DayStrip strip) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: SizedBox(width: 440, child: DayStripView(strip: strip)),
        ),
      ),
    );
  }

  testWidgets('names the day and the location', (tester) async {
    await pumpStrip(tester, _strip);

    expect(find.text('Tuesday 15 December · Gent'), findsOneWidget);
  });

  testWidgets('shows every person and every shift', (tester) async {
    await pumpStrip(tester, _strip);

    expect(find.text('Tom'), findsOneWidget);
    expect(find.text('Lien'), findsOneWidget);
    expect(find.text('07-15'), findsOneWidget);
    expect(find.text('07-13 · new'), findsOneWidget);
    expect(find.text('12-18'), findsOneWidget);
  });

  testWidgets('puts an overlapping draft under the shift it overlaps', (
    tester,
  ) async {
    await pumpStrip(tester, _strip);

    final existingTop = tester.getTopLeft(find.text('07-15')).dy;
    final draftTop = tester.getTopLeft(find.text('07-13 · new')).dy;
    expect(draftTop, greaterThan(existingTop));
  });

  testWidgets('says when the location is closed', (tester) async {
    await pumpStrip(
      tester,
      DayStrip(
        day: DateTime(2026, 12, 14),
        locationName: 'Gent',
        rows: _strip.rows,
      ),
    );

    expect(find.text('Closed'), findsOneWidget);
  });

  testWidgets('says so when nobody else works there', (tester) async {
    await pumpStrip(
      tester,
      DayStrip(
        day: DateTime(2026, 12, 15),
        locationName: 'Gent',
        rows: [_strip.rows.first],
      ),
    );

    expect(find.text('Nobody else works here that day.'), findsOneWidget);
  });

  testWidgets('reads each row as one sentence', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpStrip(tester, _strip);

    expect(
      find.bySemanticsLabel('Tom: new shift 07:00 to 13:00'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
