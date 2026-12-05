import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/core/theme/surface.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';

/// Temporary page to check the theme by eye. Deleting it once the router and
/// real screens exist.
class ThemePreviewPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(appThemeProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tokens = AppTokens.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.s6),
          children: [
            Text('Shift planner', style: text.headlineSmall),
            const SizedBox(height: AppSpace.s4),
            Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<AppTheme>(
                segments: const [
                  ButtonSegment(value: AppTheme.light, label: Text('Light')),
                  ButtonSegment(value: AppTheme.dark, label: Text('Dark')),
                ],
                selected: {active},
                onSelectionChanged: (selection) =>
                    ref.read(appThemeProvider.notifier).select(selection.first),
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            Surface(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('raised: a panel on the page'),
                  const SizedBox(height: AppSpace.s3),
                  const Surface(
                    level: SurfaceLevel.well,
                    radius: AppRadius.md,
                    padding: EdgeInsets.all(AppSpace.s3),
                    child: Text('well: an input inside the panel'),
                  ),
                  const SizedBox(height: AppSpace.s6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Surface(
                      level: SurfaceLevel.pop,
                      radius: AppRadius.xl,
                      padding: const EdgeInsets.all(AppSpace.s4),
                      child: Text(
                        'pop: a menu floating above it',
                        style: TextStyle(color: scheme.onSurface),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final color in LocationColor.values)
                  _LocationChip(
                    label: color.name,
                    colors: tokens.location(color),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s6),
            Text(
              'Muted text',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            Text('Faint text', style: TextStyle(color: tokens.faint)),
            Text('Warning text', style: TextStyle(color: tokens.warnText)),
            Text('Error text', style: TextStyle(color: scheme.error)),
          ],
        ),
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const new({required this.label, required this.colors});

  final String label;
  final ChipColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s2,
          vertical: AppSpace.s1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.dot,
                shape: BoxShape.circle,
              ),
              child: const SizedBox.square(dimension: 7),
            ),
            const SizedBox(width: AppSpace.s1 + 2),
            Text(
              label,
              style: TextStyle(
                color: colors.foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
