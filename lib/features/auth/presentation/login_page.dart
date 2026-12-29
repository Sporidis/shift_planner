import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';
import 'package:shift_planner/core/widgets/brand_mark.dart';
import 'package:shift_planner/core/widgets/pill_switch.dart';
import 'package:shift_planner/features/auth/domain/entities/demo_account.dart';
import 'package:shift_planner/features/auth/domain/use_cases/sign_in.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_planner/features/auth/presentation/providers/sign_in_provider.dart';
import 'package:shift_planner/features/auth/presentation/sign_in_form.dart';
import 'package:shift_planner/features/auth/presentation/widgets/demo_account_list.dart';
import 'package:shift_planner/features/auth/presentation/widgets/sign_in_error_line.dart';

/// The sign-in screen: a card with the bakery's name, email and password,
/// and the demo accounts to try the app with. Bottom right, a switch for
/// the theme.
///
/// Signing in hands the session to the auth provider; the router then
/// opens the right page for that role.
class LoginPage extends ConsumerStatefulWidget {
  const new({super.key});

  /// Keys for tests, so a changed text does not break them.
  static const emailKey = Key('login-email');
  static const passwordKey = Key('login-password');
  static const signInButtonKey = Key('login-sign-in');

  /// The row that fills in the demo account with [email].
  static Key demoAccountKey(String email) => DemoAccountList.rowKey(email);

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _isSigningIn = false;

  /// What went wrong with the last try; `null` when nothing did, or once
  /// the manager types again.
  String? _error;

  /// Counts the failed tries, so each one shakes the error again.
  int _failedTries = 0;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  void _fail(String error) => setState(() {
    _isSigningIn = false;
    _error = error;
    _failedTries++;
  });

  /// Fills in [account], ready to sign in with.
  void _useDemoAccount(DemoAccount account) {
    _email.text = account.email;
    _password.text = account.password;
    _clearError();
  }

  Future<void> _signIn() async {
    if (_isSigningIn) return;

    final formError = signInFormError(
      email: _email.text,
      password: _password.text,
    );
    if (formError != null) {
      _fail(formError);
      return;
    }

    setState(() {
      _isSigningIn = true;
      _error = null;
    });
    final result = await ref.read(signInProvider)(
      SignInInput(email: _email.text, password: _password.text),
    );
    if (!mounted) return;

    switch (result) {
      case Ok(value: final session):
        // The router sees it and leaves this page.
        ref.read(authProvider.notifier).signIn(session);
      case Err(failure: WrongCredentials()):
        _fail('Email or password is incorrect.');
      case Err():
        _fail("Signing in didn't work. Try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s5,
                  vertical: AppSpace.s8 + AppSpace.s2,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: _card(context),
                ),
              ),
            ),
            const Positioned(
              right: AppSpace.s5,
              bottom: AppSpace.s5,
              child: _ThemeSwitch(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final error = _error;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.06),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            const BrandMark(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Sign in',
                    style: text.titleLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                Text(
                  'Use your work email.',
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (error != null) SignInErrorLine(error, shakeKey: _failedTries),
            _LabeledField(
              label: Text('Email', style: muted),
              child: TextField(
                key: LoginPage.emailKey,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: _fieldDecoration(
                  context,
                  hint: 'name@dekorenaar.be',
                  hasError: error != null,
                ),
                onChanged: (_) => _clearError(),
              ),
            ),
            _LabeledField(
              label: Row(
                children: [
                  Expanded(child: Text('Password', style: muted)),
                  _ForgotPasswordLink(style: muted),
                ],
              ),
              child: TextField(
                key: LoginPage.passwordKey,
                controller: _password,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                decoration: _fieldDecoration(context, hasError: error != null),
                onChanged: (_) => _clearError(),
                onSubmitted: (_) => _signIn(),
              ),
            ),
            _SignInButton(isSigningIn: _isSigningIn, onPressed: _signIn),
            DemoAccountList(onPick: _useDemoAccount),
          ],
        ),
      ),
    );
  }

  /// The design's field: 38 high, a well-colored fill, a strong line that
  /// turns red with an error.
  InputDecoration _fieldDecoration(
    BuildContext context, {
    required bool hasError,
    String? hint,
  }) {
    final colors = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );
    final line = hasError ? colors.error : colors.outline;

    return InputDecoration(
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: colors.surfaceContainerHighest,
      constraints: const BoxConstraints(minHeight: 38),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      enabledBorder: border(line),
      focusedBorder: border(hasError ? colors.error : colors.primary, width: 2),
    );
  }
}

/// A field's label above it, 6 apart.
class _LabeledField extends StatelessWidget {
  const new({required this.label, required this.child});

  final Widget label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [label, child],
    );
  }
}

/// "Forgot password?": there is no reset without a server yet, so it says
/// who can help.
class _ForgotPasswordLink extends StatelessWidget {
  const new({required this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ask your manager to send you a new invitation.'),
          ),
        ),
        child: Text(
          'Forgot password?',
          style: style?.copyWith(
            decoration: TextDecoration.underline,
            decorationColor: style?.color,
          ),
        ),
      ),
    );
  }
}

/// "Sign in", or a small spinner and "Signing in…" while it works. Stays
/// dark while busy, as in the design, but does nothing then.
class _SignInButton extends StatelessWidget {
  const new({required this.isSigningIn, required this.onPressed});

  final bool isSigningIn;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 38,
      child: FilledButton(
        key: LoginPage.signInButtonKey,
        onPressed: isSigningIn ? () {} : onPressed,
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpace.s2,
          children: [
            if (isSigningIn)
              SizedBox.square(
                dimension: 13,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.onPrimary,
                ),
              ),
            Text(isSigningIn ? 'Signing in…' : 'Sign in'),
          ],
        ),
      ),
    );
  }
}

/// Light / Dark, bottom right. Glass joins it once that theme exists.
class _ThemeSwitch extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PillSwitch<AppTheme>(
      emphasis: PillEmphasis.ink,
      semanticLabel: 'Theme',
      options: const [(AppTheme.light, 'Light'), (AppTheme.dark, 'Dark')],
      selected: ref.watch(appThemeProvider),
      onSelected: ref.read(appThemeProvider.notifier).select,
    );
  }
}
