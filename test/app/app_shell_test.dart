import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/app/app.dart';
import 'package:shift_planner/app/app_sidebar.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_planner/features/employees/presentation/employees_page.dart';

import '../helpers/app_test_overrides.dart';

void main() {
  late ProviderContainer container;

  /// Pumps the app in a window [width] pixels wide, signed in as Sarah.
  Future<void> pumpAppAt(WidgetTester tester, double width) async {
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    container = ProviderContainer.test(overrides: appTestOverrides)
      ..read(authProvider.notifier).signInAsManager();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the sidebar on wide screens', (tester) async {
    await pumpAppAt(tester, 1200);

    expect(find.byType(AppSidebar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('shows a bottom bar on phones', (tester) async {
    await pumpAppAt(tester, 400);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);
  });

  testWidgets('switches at exactly 900 pixels', (tester) async {
    await pumpAppAt(tester, 900);

    expect(find.byType(AppSidebar), findsOneWidget);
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

  group('the sidebar', () {
    testWidgets('shows the bakery, the pages and who is signed in', (
      tester,
    ) async {
      await pumpAppAt(tester, 1200);

      expect(find.text('De Korenaar'), findsOneWidget);
      expect(find.text('V2'), findsOneWidget);
      expect(find.text('Sarah Claes'), findsOneWidget);
    });

    testWidgets('switches the theme', (tester) async {
      await pumpAppAt(tester, 1200);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(container.read(appThemeProvider), AppTheme.dark);
    });
  });

  testWidgets('switches the theme from the app bar on a phone', (tester) async {
    await pumpAppAt(tester, 400);

    await tester.tap(find.byTooltip('Theme'));
    await tester.pumpAndSettle();
    // The menu item is what takes the tap, not its text.
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<AppTheme>, 'Dark'),
    );
    await tester.pumpAndSettle();

    expect(container.read(appThemeProvider), AppTheme.dark);
  });
}
