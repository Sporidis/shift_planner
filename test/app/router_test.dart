import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/app/app.dart';
import 'package:shift_planner/app/app_shell.dart';
import 'package:shift_planner/app/employee_shell.dart';
import 'package:shift_planner/app/router.dart';
import 'package:shift_planner/app/routes.dart';
import 'package:shift_planner/features/auth/presentation/login_page.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_planner/features/auth/presentation/widgets/sign_out_button.dart';

void main() {
  late ProviderContainer container;

  Future<void> pumpApp(WidgetTester tester) async {
    container = ProviderContainer.test();
    container.read(authProvider.notifier).signInAsManager();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> goTo(WidgetTester tester, String path) async {
    container.read(routerProvider).go(path);
    await tester.pumpAndSettle();
  }

  testWidgets('opens on the schedule', (tester) async {
    await pumpApp(tester);

    expect(find.text('Schedule Page'), findsOneWidget);
  });

  testWidgets('every route shows its page', (tester) async {
    await pumpApp(tester);

    for (final (path, title) in [
      (Routes.employees, 'Employees Page'),
      (Routes.locations, 'Locations Page'),
      (Routes.schedule, 'Schedule Page'),
    ]) {
      await goTo(tester, path);
      expect(find.text(title), findsOneWidget, reason: path);
    }
  });

  testWidgets('the manager pages sit inside the shell', (tester) async {
    await pumpApp(tester);

    await goTo(tester, Routes.employees);

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(EmployeeShell), findsNothing);
  });

  testWidgets('a manager typing /my-shifts stays on the schedule', (
    tester,
  ) async {
    await pumpApp(tester);

    await goTo(tester, Routes.myShifts);

    expect(find.text('Schedule Page'), findsOneWidget);
    expect(find.text('My Shifts Page'), findsNothing);
  });

  testWidgets('signing in on the login page opens the schedule', (
    tester,
  ) async {
    container = ProviderContainer.test();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Login Page'), findsOneWidget);

    await tester.tap(find.byKey(LoginPage.managerButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Schedule Page'), findsOneWidget);
  });

  testWidgets('signing in as an employee opens their own shifts', (
    tester,
  ) async {
    container = ProviderContainer.test();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(LoginPage.employeeButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('My Shifts Page'), findsOneWidget);
  });

  testWidgets('an unknown address goes to the start page', (tester) async {
    await pumpApp(tester); // signed in as manager

    await goTo(tester, '/does-not-exist');

    expect(find.text('Schedule Page'), findsOneWidget);
  });

  testWidgets('signing out from the shell goes back to login', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(SignOutButton.signOutButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Login Page'), findsOneWidget);
  });

  testWidgets('an employee can sign out too', (tester) async {
    container = ProviderContainer.test();
    container.read(authProvider.notifier).signInAsEmployee('lien');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();
    expect(find.text('My Shifts Page'), findsOneWidget);
    expect(find.byType(EmployeeShell), findsOneWidget);

    await tester.tap(find.byKey(SignOutButton.signOutButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Login Page'), findsOneWidget);
  });
}
