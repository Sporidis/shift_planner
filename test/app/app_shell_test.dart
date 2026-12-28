import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/app/app.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_planner/features/employees/presentation/employees_page.dart';

import '../helpers/app_test_overrides.dart';

void main() {
  /// Pumps the app in a window [width] pixels wide.
  Future<void> pumpAppAt(WidgetTester tester, double width) async {
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer.test(overrides: appTestOverrides)
      ..read(authProvider.notifier).signInAsManager();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows a side rail on wide screens', (tester) async {
    await pumpAppAt(tester, 1200);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('shows a bottom bar on phones', (tester) async {
    await pumpAppAt(tester, 400);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('switches at exactly 900 pixels', (tester) async {
    await pumpAppAt(tester, 900);

    expect(find.byType(NavigationRail), findsOneWidget);
  });

  for (final width in [1200.0, 400.0]) {
    testWidgets('opens a page from the navigation at $width px', (
      tester,
    ) async {
      await pumpAppAt(tester, width);

      await tester.tap(find.text('Employees'));
      await tester.pumpAndSettle();
      expect(find.byType(EmployeesPage), findsOneWidget);

      await tester.tap(find.text('Locations'));
      await tester.pumpAndSettle();
      expect(find.text('Locations Page'), findsOneWidget);
    });
  }
}
