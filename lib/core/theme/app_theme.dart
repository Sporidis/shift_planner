import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_colors.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';

/// The themes the app knows. Glass exists in code but is not offered in the
/// UI yet.
enum AppTheme { light, dark, glass }

/// Builds the [ThemeData] for [theme].
ThemeData buildTheme(AppTheme theme) => switch (theme) {
  AppTheme.light => _build(lightScheme, lightTokens),
  AppTheme.dark => _build(darkScheme, darkTokens),
  // Not designed in code yet: uses dark until the glass issue is done.
  AppTheme.glass => _build(darkScheme, darkTokens),
};

ThemeData _build(ColorScheme scheme, AppTokens tokens) {
  final panelShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.lg),
    side: BorderSide(color: scheme.outlineVariant),
  );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: scheme.surface,
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    // Borders instead of shadows: that is how the design shows depth,
    // and it keeps working once surfaces turn see-through in glass.
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: panelShape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainer,
      elevation: 0,
    ),
    extensions: [tokens],
  );
}
