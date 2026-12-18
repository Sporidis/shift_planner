import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/app/router.dart';
import 'package:shift_planner/core/theme/app_background.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';

/// Root widget of the app.
class App extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(appThemeProvider);

    return MaterialApp.router(
      title: 'Shift planner',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(theme),
      // MaterialApp animates between themes using each extension's lerp.
      themeAnimationDuration: AppMotion.slow,
      themeAnimationCurve: AppMotion.curve,
      // Wraps every page, so the background is defined once.
      builder: (context, child) => AppBackground(child: child!),
      // Temporary: replaced by the router in the app shell issue.
      routerConfig: ref.watch(routerProvider),
    );
  }
}
