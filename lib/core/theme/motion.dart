import 'package:flutter/widgets.dart';

/// Less motion, as the system's accessibility settings ask for it, in one
/// place: every animation asks here instead of checking for itself.
extension Motion on BuildContext {
  /// Whether the system asks for less motion. `false` where nothing says,
  /// e.g. without a MediaQuery.
  bool get reducesMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// How long an animation of [duration] runs: none at all with less
  /// motion, so things are simply where they end up.
  Duration motion(Duration duration) =>
      reducesMotion ? Duration.zero : duration;
}
