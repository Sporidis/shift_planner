import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shift_planner/app/app_shell.dart';
import 'package:shift_planner/app/routes.dart';
import 'package:shift_planner/features/auth/presentation/login_page.dart';
import 'package:shift_planner/features/employees/presentation/employees_page.dart';
import 'package:shift_planner/features/locations/presentation/locations_page.dart';
import 'package:shift_planner/features/schedule/presentation/my_shifts_page.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.schedule,
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: Routes.myShifts,
        builder: (context, state) => const MyShiftsPage(),
      ),
      // Manager pages: one branch per tab, each keeps its own state.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.schedule,
                builder: (context, state) => const SchedulePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.employees,
                builder: (context, state) => const EmployeesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.locations,
                builder: (context, state) => const LocationsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
