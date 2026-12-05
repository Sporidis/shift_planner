import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';

/// Which kind of surface, matching the design tokens.
enum SurfaceLevel {
  /// Sidebar (`--side`).
  side,

  /// Panels and cards (`--raised`).
  raised,

  /// Dialogs, menus, popovers (`--pop`).
  pop,

  /// Inputs and sunken areas (`--well`).
  well,
}

/// A panel with background, border and rounded corners from the theme.
///
/// Every panel in the app uses this instead of its own `BoxDecoration`.
/// When glass arrives, only this widget changes: it blurs what is behind
/// it as soon as the theme's `blur` is above 0.
class Surface extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.level = SurfaceLevel.raised,
    this.radius = AppRadius.lg,
    this.padding,
  });

  final Widget child;
  final SurfaceLevel level;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final borderRadius = BorderRadius.circular(radius);
    final padding = this.padding;

    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: _colorFor(scheme),
        borderRadius: borderRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: level == SurfaceLevel.pop ? tokens.popShadow : null,
      ),
      child: padding == null ? child : Padding(padding: padding, child: child),
    );

    if (tokens.blur == 0) return box;

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: tokens.blur, sigmaY: tokens.blur),
        child: box,
      ),
    );
  }

  Color _colorFor(ColorScheme scheme) => switch (level) {
    SurfaceLevel.side => scheme.surfaceContainer,
    SurfaceLevel.raised => scheme.surfaceContainerLow,
    SurfaceLevel.pop => scheme.surfaceContainerHigh,
    SurfaceLevel.well => scheme.surfaceContainerHighest,
  };
}
