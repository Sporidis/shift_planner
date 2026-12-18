import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The frame around the manager pages. Navigation comes in the next step.
class AppShell extends StatelessWidget {
  const new({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(body: navigationShell);
}
