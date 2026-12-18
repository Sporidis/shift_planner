import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';

/// Demo sign-in. The real sign-in screen replaces this later.
class LoginPage extends ConsumerWidget {
  const new({super.key});

  /// Keys for tests, so a changed button text does not break them.
  static const managerButtonKey = Key('login-manager');
  static const employeeButtonKey = Key('login-employee');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s3,
          children: [
            const Text('Login Page'),
            FilledButton(
              key: managerButtonKey,
              onPressed: () =>
                  ref.read(authProvider.notifier).signInAsManager(),
              child: const Text('Continue as Manager'),
            ),
            OutlinedButton(
              key: employeeButtonKey,
              onPressed: () =>
                  ref.read(authProvider.notifier).signInAsEmployee('lien'),
              child: const Text('Continue as Employee'),
            ),
          ],
        ),
      ),
    );
  }
}
