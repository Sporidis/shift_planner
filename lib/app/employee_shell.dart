import 'package:flutter/material.dart';
import 'package:shift_planner/features/auth/presentation/widgets/sign_out_button.dart';

/// The frame around the employee pages: a top bar with sign out.
///
/// The counterpart of `AppShell`, so the pages themselves stay free of
/// sign-out logic.
class EmployeeShell extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: const [SignOutButton()]),
      body: child,
    );
  }
}
