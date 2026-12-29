import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';
import 'package:shift_planner/features/auth/data/demo_accounts.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';
import 'package:shift_planner/features/auth/domain/use_cases/sign_in.dart';
import 'package:shift_planner/features/auth/presentation/login_page.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_planner/features/auth/presentation/providers/sign_in_provider.dart';

void main() {
  late ProviderContainer container;

  /// How long signing in takes here: long enough to see it working.
  const signInDelay = Duration(milliseconds: 300);

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1200, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    container = ProviderContainer.test(
      overrides: [
        signInProvider.overrideWithValue(
          const SignIn(accounts: demoAccounts, delay: signInDelay),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildTheme(AppTheme.light),
          home: const LoginPage(),
        ),
      ),
    );
  }

  Future<void> fillIn(
    WidgetTester tester, {
    required String email,
    required String password,
  }) async {
    await tester.enterText(find.byKey(LoginPage.emailKey), email);
    await tester.enterText(find.byKey(LoginPage.passwordKey), password);
  }

  Future<void> tapSignIn(WidgetTester tester) =>
      tester.tap(find.byKey(LoginPage.signInButtonKey));

  testWidgets('shows the bakery, the form and the demo accounts', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('De Korenaar'), findsOneWidget);
    expect(find.text('Sign in'), findsNWidgets(2)); // the title and the button
    expect(find.text('Use your work email.'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    for (final account in demoAccounts) {
      expect(find.text(account.email), findsOneWidget);
    }
  });

  testWidgets('asks for both fields before it tries', (tester) async {
    await pumpPage(tester);

    await tapSignIn(tester);
    await tester.pumpAndSettle();

    expect(find.text('Enter your email and password.'), findsOneWidget);
    expect(container.read(authProvider), isNull);
  });

  testWidgets('fills in a demo account with one tap', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(LoginPage.demoAccountKey('tom@dekorenaar.be')));
    await tester.pump();

    expect(find.text('tom@dekorenaar.be'), findsNWidgets(2)); // field and row
    final password = tester.widget<TextField>(
      find.byKey(LoginPage.passwordKey),
    );
    expect(password.controller?.text, demoPassword);
  });

  testWidgets('shows that it is signing in, then signs in', (tester) async {
    await pumpPage(tester);
    await fillIn(tester, email: 'sarah@dekorenaar.be', password: demoPassword);

    await tapSignIn(tester);
    await tester.pump();

    expect(find.text('Signing in…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(signInDelay);

    // Signed in. The spinner keeps going until the router leaves this page,
    // and there is no router here: no pumpAndSettle, it would never settle.
    expect(container.read(authProvider), const Session.manager());
  });

  testWidgets('says so when the email or password is wrong', (tester) async {
    await pumpPage(tester);
    await fillIn(tester, email: 'sarah@dekorenaar.be', password: 'wrong');

    await tapSignIn(tester);
    await tester.pump(signInDelay);
    await tester.pumpAndSettle();

    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(find.text('Sign in'), findsNWidgets(2)); // ready to try again
    expect(container.read(authProvider), isNull);
  });

  testWidgets('drops the error once the manager types again', (tester) async {
    await pumpPage(tester);
    await tapSignIn(tester);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(LoginPage.emailKey), 's');
    await tester.pump();

    expect(find.text('Enter your email and password.'), findsNothing);
  });

  testWidgets('says who can help with a forgotten password', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Forgot password?'));
    await tester.pump();

    expect(
      find.text('Ask your manager to send you a new invitation.'),
      findsOneWidget,
    );
  });

  testWidgets('switches the theme', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(container.read(appThemeProvider), AppTheme.dark);
  });
}
