import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/features/auth/data/demo_accounts.dart';
import 'package:shift_planner/features/auth/domain/entities/demo_account.dart';

/// Under a line: how people get an account, and the demo accounts, each
/// filling in the form with one tap.
class DemoAccountList extends StatelessWidget {
  const new({required this.onPick, super.key});

  /// The row that fills in the demo account with [email].
  static Key rowKey(String email) => Key('login-demo-$email');

  final void Function(DemoAccount account) onPick;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.onSurfaceVariant, height: 1.5);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Text(
              'No account? Your manager sends an invitation by email.',
              style: muted,
            ),
            for (final account in demoAccounts)
              _DemoAccountRow(account, onTap: () => onPick(account)),
            Text('Demo password for all three: $demoPassword', style: muted),
          ],
        ),
      ),
    );
  }
}

/// "Sarah · Manager" and her email: tap to fill them in.
class _DemoAccountRow extends StatelessWidget {
  const new(this.account, {required this.onTap});

  final DemoAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      hint: 'Fill in ${account.name}',
      child: InkWell(
        key: DemoAccountList.rowKey(account.email),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s2,
            vertical: 6,
          ),
          child: Row(
            spacing: AppSpace.s2,
            children: [
              Text(
                account.name,
                style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                account.roleLabel,
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              const Spacer(),
              Flexible(
                flex: 3,
                child: Text(
                  account.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
