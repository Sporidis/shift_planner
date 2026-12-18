import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/main.directories.g.dart';

void main() {
  runApp(const WidgetbookApp());
}

@widgetbook.App()
class WidgetbookApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Widgetbook.material(
      directories: directories,
      addons: [
        ViewportAddon(Viewports.all),
        MaterialThemeAddon(
          themes: [
            WidgetbookTheme(
              name: 'Light',
              data: _widgetbookTheme(AppTheme.light),
            ),
            WidgetbookTheme(
              name: 'Dark',
              data: _widgetbookTheme(AppTheme.dark),
            ),
          ],
        ),
        TextScaleAddon(min: 1),
        AlignmentAddon(),
      ],
    );
  }
}

/// Widgetbook consumes `shift_planner` as a dependency, so Flutter registers
/// its Inter font as `packages/shift_planner/Inter`, not `Inter`. Re-point the
/// app theme's text styles at that name; the app itself keeps plain `Inter`.
ThemeData _widgetbookTheme(AppTheme theme) {
  final data = buildTheme(theme);
  return data.copyWith(
    textTheme: data.textTheme.apply(package: 'shift_planner'),
    primaryTextTheme: data.primaryTextTheme.apply(package: 'shift_planner'),
  );
}
