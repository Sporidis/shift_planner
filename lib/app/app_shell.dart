import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shift_planner/app/app_sidebar.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';
import 'package:shift_planner/core/widgets/page_entrance.dart';
import 'package:shift_planner/features/auth/presentation/widgets/sign_out_button.dart';

/// The frame around the manager pages: the design's sidebar on wide
/// screens, a bottom bar on phones.
class AppShell extends StatelessWidget {
  const new({required this.navigationShell, super.key});

  /// Holds the pages of every tab and knows which one is active.
  final StatefulNavigationShell navigationShell;

  static const List<AppDestination> _destinations = [
    (
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month,
      label: 'Schedule',
      note: null,
    ),
    (
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: 'Employees',
      note: null,
    ),
    (
      icon: Icons.place_outlined,
      selectedIcon: Icons.place,
      label: 'Locations',
      // Managing locations comes in V2: the page only shows them now.
      note: 'V2',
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
            AppSidebar(
              destinations: _destinations,
              selectedIndex: navigationShell.currentIndex,
              onSelected: _select,
            ),
            Expanded(
              child: PageEntrance(
                page: navigationShell.currentIndex,
                child: navigationShell,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(actions: const [_ThemeMenu(), SignOutButton()]),
      body: PageEntrance(
        page: navigationShell.currentIndex,
        child: navigationShell,
      ),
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

/// The theme on a phone, where there is no sidebar: a menu in the app bar
/// with Light and Dark, the current one ticked.
class _ThemeMenu extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(appThemeProvider);

    return PopupMenuButton<AppTheme>(
      tooltip: 'Theme',
      icon: const Icon(Icons.contrast),
      onSelected: ref.read(appThemeProvider.notifier).select,
      itemBuilder: (_) => [
        // Glass joins once that theme exists.
        for (final (theme, label) in const [
          (AppTheme.light, 'Light'),
          (AppTheme.dark, 'Dark'),
        ])
          CheckedPopupMenuItem(
            value: theme,
            checked: theme == selected,
            child: Text(label),
          ),
      ],
    );
  }
}
