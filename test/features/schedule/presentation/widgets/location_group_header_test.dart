import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/location_group_header.dart';

void main() {
  Future<void> pumpHeader(
    WidgetTester tester, {
    String name = 'Gent',
    LocationColor color = LocationColor.blue,
    int peopleCount = 4,
    String? leadName,
    double width = 600,
    AppTheme theme = AppTheme.light,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(theme),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: LocationGroupHeader(
                name: name,
                color: color,
                peopleCount: peopleCount,
                leadName: leadName,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The fill of the location dot.
  Color? dotColor(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(LocationGroupHeader),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    return (box.decoration as BoxDecoration).color;
  }

  testWidgets('shows the location name', (tester) async {
    await pumpHeader(tester);

    expect(find.text('Gent'), findsOneWidget);
  });

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('colors the dot with the location in ${theme.name}', (
      tester,
    ) async {
      await pumpHeader(tester, theme: theme);
      final tokens = AppTokens.of(
        tester.element(find.byType(LocationGroupHeader)),
      );

      expect(dotColor(tester), tokens.location(LocationColor.blue).dot);
    });
  }

  group('meta', () {
    testWidgets('counts people', (tester) async {
      await pumpHeader(tester);

      expect(find.text('4 people'), findsOneWidget);
    });

    testWidgets('says person for one', (tester) async {
      await pumpHeader(tester, peopleCount: 1);

      expect(find.text('1 person'), findsOneWidget);
    });

    testWidgets('names the lead when there is one', (tester) async {
      await pumpHeader(tester, leadName: 'Tom');

      expect(find.text('4 people · lead: Tom'), findsOneWidget);
    });

    testWidgets('leaves the lead out when there is none', (tester) async {
      await pumpHeader(tester);

      expect(find.textContaining('lead'), findsNothing);
    });
  });

  testWidgets('cuts long text off instead of overflowing', (tester) async {
    await pumpHeader(
      tester,
      name: 'Destelbergen',
      leadName: 'Alexandra-Charlotte',
      peopleCount: 12,
      width: 320,
    );

    // An overflow would be reported as an exception by the test framework.
    expect(tester.takeException(), isNull);
    expect(find.text('Destelbergen'), findsOneWidget);
  });
}
