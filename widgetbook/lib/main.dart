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
            WidgetbookTheme(name: 'Light', data: buildTheme(AppTheme.light)),
            WidgetbookTheme(name: 'Dark', data: buildTheme(AppTheme.dark)),
          ],
        ),
        TextScaleAddon(min: 1),
        AlignmentAddon(),
      ],
    );
  }
}
