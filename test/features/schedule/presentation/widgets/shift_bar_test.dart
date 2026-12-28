import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/flash_highlight.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';

void main() {
  Future<void> pumpBar(
    WidgetTester tester, {
    List<String> warnings = const [],
    VoidCallback? onTap,
    Key? flashKey,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              height: 24,
              child: ShiftBar(
                start: DateTime(2026, 12, 15, 7),
                end: DateTime(2026, 12, 15, 15, 30),
                color: LocationColor.blue,
                locationName: 'Ghent',
                warnings: warnings,
                onTap: onTap,
                flashKey: flashKey,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The border the bar is drawn with.
  BorderSide borderOf(WidgetTester tester) {
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(ShiftBar),
        matching: find.byType(Material),
      ),
    );
    return (material.shape! as RoundedRectangleBorder).side;
  }

  testWidgets('shows the short times', (tester) async {
    await pumpBar(tester);

    expect(find.text('07-15:30'), findsOneWidget);
  });

  testWidgets('reports a tap', (tester) async {
    var taps = 0;
    await pumpBar(tester, onTap: () => taps++);

    await tester.tap(find.byType(ShiftBar));

    expect(taps, 1);
  });

  testWidgets('has a tooltip with the location and full times', (tester) async {
    await pumpBar(tester);

    expect(find.byTooltip('Ghent. 07:00-15:30'), findsOneWidget);
  });

  testWidgets('reads out the location and times', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpBar(tester, onTap: () {});

    expect(find.bySemanticsLabel('Ghent, 07:00 to 15:30'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('gets a warn border when it breaks a rule', (tester) async {
    await pumpBar(tester, warnings: ['Lien is a student.']);
    final tokens = AppTokens.of(tester.element(find.byType(ShiftBar)));

    expect(borderOf(tester).color, tokens.warn);
    expect(borderOf(tester).width, 1.5);
  });

  testWidgets('shows a warning icon only when it breaks a rule', (
    tester,
  ) async {
    await pumpBar(tester);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);

    await pumpBar(tester, warnings: ['Lien is a student.']);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  testWidgets('explains each broken rule on its own line', (tester) async {
    await pumpBar(
      tester,
      warnings: ['Lien is a student.', 'Lien has only 9 h rest.'],
    );

    expect(
      find.byTooltip(
        'Ghent. 07:00-15:30\nLien is a student.\nLien has only 9 h rest.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('flashes only when it is pointed out', (tester) async {
    await pumpBar(tester);
    expect(find.byType(FlashHighlight), findsNothing);

    await pumpBar(tester, flashKey: const ValueKey(1));
    expect(find.byType(FlashHighlight), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('keeps a quiet border otherwise', (tester) async {
    await pumpBar(tester);
    final tokens = AppTokens.of(tester.element(find.byType(ShiftBar)));

    expect(borderOf(tester).color, isNot(tokens.warn));
  });
}
