import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_badge.dart';

void main() {
  /// Shows [badge] inside the real [theme].
  Future<void> pumpBadge(
    WidgetTester tester,
    PersonBadge badge, {
    AppTheme theme = AppTheme.light,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(theme),
        home: Scaffold(body: Center(child: badge)),
      ),
    );
  }

  /// The box the badge paints: background and border.
  BoxDecoration decorationOf(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(PersonBadge),
        matching: find.byType(DecoratedBox),
      ),
    );
    return box.decoration as BoxDecoration;
  }

  /// The color [text] is actually drawn in.
  Color? textColorOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

  /// The color of the badge's border (the same on all four sides).
  Color borderColorOf(WidgetTester tester) =>
      (decorationOf(tester).border! as Border).top.color;

  group('lead', () {
    testWidgets('says Lead', (tester) async {
      await pumpBadge(tester, const PersonBadge.lead(color: LocationColor.red));

      expect(find.text('Lead'), findsOneWidget);
      expect(find.text('Student'), findsNothing);
    });

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('uses the colors of its location in ${theme.name}', (
        tester,
      ) async {
        await pumpBadge(
          tester,
          const PersonBadge.lead(color: LocationColor.red),
          theme: theme,
        );
        final tokens = AppTokens.of(tester.element(find.byType(PersonBadge)));
        final red = tokens.location(LocationColor.red);

        expect(decorationOf(tester).color, red.background);
        expect(textColorOf(tester, 'Lead'), red.foreground);
        expect(borderColorOf(tester), red.dot.withValues(alpha: 0.4));
      });
    }
  });

  group('student', () {
    testWidgets('says Student', (tester) async {
      await pumpBadge(tester, const PersonBadge.student());

      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Lead'), findsNothing);
    });

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('uses neutral colors in ${theme.name}', (tester) async {
        await pumpBadge(tester, const PersonBadge.student(), theme: theme);
        final colors = Theme.of(tester.element(find.byType(PersonBadge)))
            .colorScheme;

        expect(decorationOf(tester).color, isNull);
        expect(textColorOf(tester, 'Student'), colors.onSurfaceVariant);
        expect(borderColorOf(tester), colors.outline);
      });
    }
  });
}
