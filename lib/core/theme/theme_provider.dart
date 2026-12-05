import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/theme/app_theme.dart';

/// The active theme. Watch it to rebuild when the user switches.
final appThemeProvider = NotifierProvider<AppThemeNotifier, AppTheme>(
  AppThemeNotifier.new,
);

/// Holds the active theme and lets the UI change it.
class AppThemeNotifier extends Notifier<AppTheme> {
  @override
  AppTheme build() => AppTheme.light;

  /// Switches to [theme]. Does nothing if it is already active.
  void select(AppTheme theme) {
    if (theme == state) return;
    state = theme;
  }
}
