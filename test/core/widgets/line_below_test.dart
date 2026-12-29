import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/widgets/line_below.dart';

void main() {
  testWidgets('draws one line under its child, in the outline color', (
    tester,
  ) async {
    final theme = buildTheme(AppTheme.light);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: LineBelow(child: Text('Row'))),
      ),
    );

    final box = tester.widget<DecoratedBox>(
      find.ancestor(of: find.text('Row'), matching: find.byType(DecoratedBox)),
    );
    final border = (box.decoration as BoxDecoration).border! as Border;

    expect(border.bottom.color, theme.colorScheme.outlineVariant);
    expect(border.top, BorderSide.none);
  });
}
