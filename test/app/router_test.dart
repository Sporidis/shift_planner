import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/app/app.dart';
import 'package:shift_planner/app/app_shell.dart';
import 'package:shift_planner/app/router.dart';
import 'package:shift_planner/app/routes.dart';

void main() {
  late ProviderContainer container;

  Future<void> pumpApp(WidgetTester tester) async {
    container = ProviderContainer.test();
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
      (Routes.myShifts, 'My Shifts Page'),
      (Routes.login, 'Login Page'),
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

    await goTo(tester, Routes.myShifts);
    expect(find.byType(AppShell), findsNothing);
  });
}
