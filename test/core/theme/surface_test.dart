import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_background.dart';
import 'package:shift_planner/core/theme/app_colors.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/surface.dart';

Widget _wrap(Widget child, {ThemeData? theme}) {
  return MaterialApp(theme: theme ?? buildTheme(AppTheme.light), home: child);
}

BoxDecoration _decorationOf(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(Surface),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return box.decoration as BoxDecoration;
}

void main() {
  group('Surface', () {
    testWidgets('raised uses surfaceContainerLow and outlineVariant', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const Surface(child: SizedBox())));

      final decoration = _decorationOf(tester);
      expect(decoration.color, isSameColorAs(lightScheme.surfaceContainerLow));
      expect(
        (decoration.border! as Border).top.color,
        isSameColorAs(lightScheme.outlineVariant),
      );
    });

    testWidgets('well uses surfaceContainerHighest', (tester) async {
      await tester.pumpWidget(
        _wrap(const Surface(level: SurfaceLevel.well, child: SizedBox())),
      );

      expect(
        _decorationOf(tester).color,
        isSameColorAs(lightScheme.surfaceContainerHighest),
      );
    });

    testWidgets('has no BackdropFilter when blur is 0', (tester) async {
      await tester.pumpWidget(_wrap(const Surface(child: SizedBox())));

      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('blurs what is behind it when blur is above 0', (tester) async {
      final glassy = buildTheme(AppTheme.light)
          .copyWith(extensions: [lightTokens.copyWith(blur: 30)]);

      await tester.pumpWidget(
        _wrap(const Surface(child: SizedBox()), theme: glassy),
      );

      expect(find.byType(BackdropFilter), findsOneWidget);
    });
    
    testWidgets('only pop has a shadow', (tester) async {
      await tester.pumpWidget(
        _wrap(const Surface(level: SurfaceLevel.pop, child: SizedBox())),
      );
      expect(_decorationOf(tester).boxShadow, isNotEmpty);

      await tester.pumpWidget(_wrap(const Surface(child: SizedBox())));
      expect(_decorationOf(tester).boxShadow, isNull);
    });
  });

  testWidgets('AppBackground paints the surface color', (tester) async {
    await tester.pumpWidget(_wrap(const AppBackground(child: SizedBox())));

    final colored = tester.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(AppBackground),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(colored.color, isSameColorAs(lightScheme.surface));
  });
}
