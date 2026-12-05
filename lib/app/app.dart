import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/app/theme_preview_page.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';

/// Root widget of the app.
class App extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(appThemeProvider);

    return MaterialApp(
      title: 'Shift planner',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(theme),
      // MaterialApp animates between themes using each extension's lerp.
      themeAnimationDuration: AppMotion.slow,
      themeAnimationCurve: AppMotion.curve,
      // Temporary: replaced by the router in the app shell issue.
      home: const ThemePreviewPage(),
    );
  }
}
