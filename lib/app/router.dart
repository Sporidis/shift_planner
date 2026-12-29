import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shift_planner/app/app_shell.dart';
import 'package:shift_planner/app/employee_shell.dart';
import 'package:shift_planner/app/routes.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';
import 'package:shift_planner/features/auth/presentation/login_page.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_planner/features/employees/presentation/employees_page.dart';
import 'package:shift_planner/features/locations/presentation/locations_page.dart';
import 'package:shift_planner/features/schedule/presentation/my_shifts_page.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.home,
    redirect: (context, state) =>
        redirectFor(ref.read(authProvider), state.matchedLocation),
    // An unknown address goes home instead of showing an error page.
    onException: (context, state, router) => router.go(Routes.home),
    routes: [
      // Never shown: the redirect above always sends '/' on. The route only
      // makes '/' a valid address; its own redirect is a safety net.
      GoRoute(path: Routes.home, redirect: (_, _) => Routes.login),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: Routes.myShifts,
        builder: (context, state) => const EmployeeShell(child: MyShiftsPage()),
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

  ref
    // Signing in or out re-runs the redirect on the current page.
    ..listen(authProvider, (_, _) => router.refresh())
    ..onDispose(router.dispose);
  return router;
});

/// Where to send someone instead, or `null` to let them through.
///
/// A plain function, so every case can be tested without widgets.
String? redirectFor(Session? session, String location) {
  final atLogin = location == Routes.login;

  if (session == null) return atLogin ? null : Routes.login;

  final home = switch (session.role) {
    Role.manager || Role.lead => Routes.schedule,
    Role.employee => Routes.myShifts,
  };
  if (atLogin || location == Routes.home) return home;

  // Each role has its own pages: the manager and leads plan, employees see
  // only their own shifts.
  final allowed = switch (session.role) {
    Role.manager || Role.lead => location != Routes.myShifts,
    Role.employee => location == Routes.myShifts,
  };
  return allowed ? null : home;
}
