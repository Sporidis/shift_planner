import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_colors.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';

void main() {
  group('buildTheme', () {
    for (final theme in AppTheme.values) {
      test('$theme has AppTokens with every location color', () {
        final tokens = buildTheme(theme).extension<AppTokens>();

        expect(tokens, isNotNull);
        expect(tokens!.locationColors.keys, containsAll(LocationColor.values));
      });
    }

    test('light and dark use their own color scheme', () {
      expect(
        buildTheme(AppTheme.light).colorScheme.brightness,
        Brightness.light,
      );
      expect(buildTheme(AppTheme.dark).colorScheme.brightness, Brightness.dark);
    });
  });

  group('AppTokens.lerp', () {
    test('returns itself when other is null', () {
      expect(identical(lightTokens.lerp(null, 0.5), lightTokens), isTrue);
    });

    test('t = 1 gives the other tokens', () {
      final result = lightTokens.lerp(darkTokens, 1);

      expect(result.warn, isSameColorAs(darkTokens.warn));
      expect(result.faint, isSameColorAs(darkTokens.faint));
      expect(
        result.location(LocationColor.blue).background,
        isSameColorAs(darkTokens.location(LocationColor.blue).background),
      );
    });

    test('blends blur halfway at t = 0.5', () {
      final glassy = darkTokens.copyWith(blur: 30);

      expect(darkTokens.lerp(glassy, 0.5).blur, closeTo(15, 0.001));
    });
  });

  group('AppTokens.copyWith', () {
    test('changes only the given field', () {
      final result = lightTokens.copyWith(blur: 30);

      expect(result.blur, 30);
      expect(result.warn, lightTokens.warn);
      expect(result.locationColors, same(lightTokens.locationColors));
    });
  });

  testWidgets('AppTokens.of reads the tokens from the theme', (tester) async {
    late AppTokens found;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.dark),
        home: Builder(
          builder: (context) {
            found = AppTokens.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(found.warn, isSameColorAs(darkTokens.warn));
  });
}
