import 'package:flutter/material.dart';

/// What sits behind the whole app.
///
/// Light and dark: the plain surface color. Glass later: a wallpaper on
/// web and mobile, or transparent on desktop so the real desktop shows.
class AppBackground extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: child,
    );
  }
}
