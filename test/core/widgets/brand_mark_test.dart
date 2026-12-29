import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/widgets/brand_mark.dart';

void main() {
  Future<void> pumpMark(WidgetTester tester, {required double width}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: const BrandMark()),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the bakery name, and reads it once', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpMark(tester, width: 300);

    expect(find.text('De Korenaar'), findsOneWidget);
    expect(find.bySemanticsLabel('K'), findsNothing);
    semantics.dispose();
  });

  testWidgets('shortens the name rather than overflowing', (tester) async {
    await pumpMark(tester, width: 60);

    expect(tester.takeException(), isNull);
  });
}
