import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';

/// Opens a dialog the way the app's dialogs come in: on a wide screen it
/// fades in and grows from a little smaller, on a phone the full-screen
/// dialog slides up from the bottom. Closing plays it backwards; with less
/// motion it is simply there.
///
/// Decides wide or phone like `AppDialogFrame`, from the same breakpoint,
/// so the motion fits the layout it opens.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Theme.of(context).dialogTheme.barrierColor ?? Colors.black54,
    // A slide across the whole screen needs a little longer than a fade.
    transitionDuration: context.motion(
      isWide ? AppMotion.slow : AppMotion.page,
    ),
    pageBuilder: (dialogContext, _, _) =>
        SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.curve,
        reverseCurve: AppMotion.curve.flipped,
      );
      if (!isWide) {
        return SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      }
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}
