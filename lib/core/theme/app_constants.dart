import 'package:flutter/animation.dart';

/// Corner radii.
abstract final class AppRadius {
  /// Badges, small chips.
  static const double sm = 4;

  /// Buttons, inputs.
  static const double md = 6;

  /// Panels, cards, shift bars.
  static const double lg = 8;

  /// Dialogs, sheets.
  static const double xl = 12;
}

/// Spacing on a 4-point scale.
abstract final class AppSpace {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
}

/// Motion: four durations, the design's easing curve and a springy one.
/// Use them through `context.motion(...)` (see motion.dart), so that less
/// motion in the system's settings turns them off.
abstract final class AppMotion {
  /// Hover, press, small state changes.
  static const Duration fast = Duration(milliseconds: 120);

  /// Toggles, chips, list items appearing.
  static const Duration medium = Duration(milliseconds: 220);

  /// Dialogs, panels, theme switch.
  static const Duration slow = Duration(milliseconds: 300);

  /// Page and week slides.
  static const Duration page = Duration(milliseconds: 380);

  /// Between one row coming in and the next, when a list first appears.
  static const Duration stagger = Duration(milliseconds: 30);

  /// How far, in logical pixels, things rise as they come in.
  static const double rise = 8;

  /// Fast start, soft landing. Same curve as the design.
  static const Curve curve = Cubic(0.2, 0, 0, 1);

  /// Goes past the end, then settles back: the jelly. For small things
  /// that move, like the back edge of a switch's pill, not for pages or
  /// dialogs, where it would feel slow and wobbly.
  static const Curve spring = Cubic(0.34, 1.56, 0.64, 1);
}

/// Screen widths where the layout changes.
abstract final class AppBreakpoints {
  /// From here on: sidebar and timeline. Below: bottom bar and list.
  static const double wide = 900;
}
