import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/widgets/pill_switch.dart';
import 'package:shift_planner/features/employees/presentation/staff.dart';

/// "Employees" and how many, the Active / Archived tabs, and the button to
/// add someone. On a phone the tabs go on a line of their own.
class EmployeesHeader extends StatelessWidget {
  const new({
    required this.activeCount,
    required this.archivedCount,
    required this.list,
    required this.onListChanged,
    required this.onNew,
    super.key,
  });

  static const newEmployeeKey = Key('employees-new');

  /// How many people are on each list: the title says how many are
  /// active, the tabs how many each.
  final int activeCount;
  final int archivedCount;
  final StaffList list;
  final void Function(StaffList list) onListChanged;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    final tabs = PillSwitch<StaffList>(
      height: 24,
      semanticLabel: 'Status',
      options: [
        (StaffList.active, 'Active $activeCount'),
        (StaffList.archived, 'Archived $archivedCount'),
      ],
      selected: list,
      onSelected: onListChanged,
    );

    final titleRow = Row(
      spacing: AppSpace.s3,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Employees',
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Text(
            '$activeCount active',
            style: text.bodyMedium?.copyWith(
              color: AppTokens.of(context).faint,
            ),
          ),
        ),
        if (isWide) tabs,
        // On a phone only the +: the words don't fit beside the title.
        if (isWide)
          FilledButton.icon(
            key: newEmployeeKey,
            onPressed: onNew,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New employee'),
          )
        else
          IconButton.filled(
            key: newEmployeeKey,
            tooltip: 'New employee',
            onPressed: onNew,
            icon: const Icon(Icons.add),
          ),
      ],
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s5,
        vertical: AppSpace.s2,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: isWide
          ? titleRow
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s2,
              children: [titleRow, tabs],
            ),
    );
  }
}
