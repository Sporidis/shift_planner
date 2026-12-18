import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/features/auth/presentation/widgets/sign_out_button.dart';

/// The frame around the manager pages: a side rail on wide screens, a
/// bottom bar on phones.
class AppShell extends StatelessWidget {
  const new({required this.navigationShell, super.key});

  /// Holds the pages of every tab and knows which one is active.
  final StatefulNavigationShell navigationShell;

  static const List<({IconData icon, String label, IconData selectedIcon})>
  _destinations = [
    (
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month,
      label: 'Schedule',
    ),
    (
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
      label: 'Employees',
    ),
    (
      icon: Icons.storefront_outlined,
      selectedIcon: Icons.storefront,
      label: 'Locations',
    ),
  ];

  void _select(int index) => navigationShell.goBranch(
    index,
    // Tapping the active tab again goes back to its first page.
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              trailing: const Padding(
                padding: EdgeInsets.only(bottom: AppSpace.s4),
                child: SignOutButton(),
              ),
              trailingAtBottom: true,
              destinations: [
                for (final destination in _destinations)
                  NavigationRailDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: Text(destination.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(actions: const [SignOutButton()]),
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _select,
        destinations: [
          for (final destination in _destinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: destination.label,
            ),
        ],
      ),
    );
  }
}
