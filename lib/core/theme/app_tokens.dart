import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/location_color.dart';

/// The three colors of a location chip: the dot, the chip background and the
/// text on it.
@immutable
class ChipColors {
  const new({
    required this.dot,
    required this.background,
    required this.foreground,
  });

  final Color dot;
  final Color background;
  final Color foreground;

  /// Blends towards [other]. Used when the theme animates.
  ChipColors lerp(ChipColors other, double t) => ChipColors(
    dot: Color.lerp(dot, other.dot, t)!,
    background: Color.lerp(background, other.background, t)!,
    foreground: Color.lerp(foreground, other.foreground, t)!,
  );
}

/// Design tokens that `ColorScheme` has no role for.
///
/// Everything with a Material role (text, surfaces, lines, error) lives in
/// the `ColorScheme`, so Material widgets pick it up automatically.
/// Only what is missing there goes here.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const new({
    required this.warn,
    required this.warnText,
    required this.faint,
    required this.focus,
    required this.locationColors,
    required this.popShadow,
    this.blur = 0,
  });

  /// Warning icons, pips and borders.
  final Color warn;

  /// Warning text on a surface (darker than [warn] for contrast).
  final Color warnText;

  /// Lowest-priority text: hints, axis labels.
  final Color faint;

  /// Keyboard focus ring.
  final Color focus;

  /// One entry per [LocationColor].
  final Map<LocationColor, ChipColors> locationColors;

  /// Shadow color for pop-up elements.
  final List<BoxShadow> popShadow;

  /// Backdrop blur for surfaces. 0 = solid (light and dark); glass later.
  final double blur;

  /// Shortcut for `Theme.of(context).extension<AppTokens>()!`.
  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>()!;

  /// The chip colors for one location color.
  ChipColors location(LocationColor color) => locationColors[color]!;

  @override
  AppTokens copyWith({
    Color? warn,
    Color? warnText,
    Color? faint,
    Color? focus,
    Map<LocationColor, ChipColors>? locationColors,
    double? blur,
    List<BoxShadow>? popShadow,
  }) {
    return AppTokens(
      warn: warn ?? this.warn,
      warnText: warnText ?? this.warnText,
      faint: faint ?? this.faint,
      focus: focus ?? this.focus,
      locationColors: locationColors ?? this.locationColors,
      popShadow: popShadow ?? this.popShadow,
      blur: blur ?? this.blur,
    );
  }

  @override
  AppTokens lerp(covariant AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      warn: Color.lerp(warn, other.warn, t)!,
      warnText: Color.lerp(warnText, other.warnText, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      locationColors: {
        for (final color in LocationColor.values)
          color: location(color).lerp(other.location(color), t),
      },
      popShadow: BoxShadow.lerpList(popShadow, other.popShadow, t)!,
      blur: blur + (other.blur - blur) * t,
    );
  }
}
