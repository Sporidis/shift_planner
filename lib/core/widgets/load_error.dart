import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';

/// Says what could not be loaded, with a way to try again: in the middle of
/// a page whose data did not come.
class LoadError extends StatelessWidget {
  const new({required this.message, required this.onRetry, super.key});

  /// "This week couldn't be loaded."
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s3,
        children: [
          Text(message, style: Theme.of(context).textTheme.titleMedium),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
