import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';
import 'package:shift_planner/features/auth/data/demo_accounts.dart';
import 'package:shift_planner/features/auth/domain/entities/demo_account.dart';
import 'package:shift_planner/features/auth/domain/use_cases/sign_in.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_planner/features/auth/presentation/providers/sign_in_provider.dart';
import 'package:shift_planner/features/auth/presentation/sign_in_form.dart';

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
  static Key demoAccountKey(String email) => Key('login-demo-$email');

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
            const _BakeryName(),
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
            if (error != null) _ErrorLine(error, shakeKey: _failedTries),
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
            _DemoAccounts(onPick: _useDemoAccount),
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

/// The square "K" and "De Korenaar".
class _BakeryName extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: FontWeight.w600);

    return Row(
      spacing: 9,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: ExcludeSemantics(
            child: Text(
              'K',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Text('De Korenaar', style: label),
      ],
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

/// The error with a red dot. A new failed try gives it a new [shakeKey],
/// and it shakes: the same words would otherwise look like nothing
/// happened.
class _ErrorLine extends StatefulWidget {
  const new(this.message, {required this.shakeKey});

  final String message;
  final int shakeKey;

  @override
  State<_ErrorLine> createState() => _ErrorLineState();
}

class _ErrorLineState extends State<_ErrorLine>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  /// Whether the first shake was started. It waits for
  /// didChangeDependencies: initState may not read the MediaQuery yet.
  bool _hasShaken = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasShaken) return;
    _hasShaken = true;
    _startShake();
  }

  @override
  void didUpdateWidget(_ErrorLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shakeKey != widget.shakeKey) _startShake();
  }

  void _startShake() {
    // With less motion asked for, the words change and that is all.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;

    return AnimatedBuilder(
      animation: _shake,
      // Two swings to each side, 4 wide, settling as it ends.
      builder: (context, child) => Transform.translate(
        offset: Offset(
          4 * math.sin(_shake.value * 4 * math.pi) * (1 - _shake.value),
          0,
        ),
        child: child,
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s2,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: error, shape: BoxShape.circle),
              ),
            ),
            Expanded(
              child: Text(
                widget.message,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: error, height: 1.45),
              ),
            ),
          ],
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

/// Under a line: how people get an account, and the demo accounts, each
/// filling in the form with one tap.
class _DemoAccounts extends StatelessWidget {
  const new({required this.onPick});

  final void Function(DemoAccount account) onPick;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.onSurfaceVariant, height: 1.5);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Text(
              'No account? Your manager sends an invitation by email.',
              style: muted,
            ),
            for (final account in demoAccounts)
              _DemoAccountRow(account, onTap: () => onPick(account)),
            Text('Demo password for all three: $demoPassword', style: muted),
          ],
        ),
      ),
    );
  }
}

/// "Sarah · Manager" and her email: tap to fill them in.
class _DemoAccountRow extends StatelessWidget {
  const new(this.account, {required this.onTap});

  final DemoAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      hint: 'Fill in ${account.name}',
      child: InkWell(
        key: LoginPage.demoAccountKey(account.email),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s2,
            vertical: 6,
          ),
          child: Row(
            spacing: AppSpace.s2,
            children: [
              Text(
                account.name,
                style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                account.roleLabel,
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              const Spacer(),
              Flexible(
                flex: 3,
                child: Text(
                  account.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Light / Dark, bottom right. Glass joins it once that theme exists.
class _ThemeSwitch extends ConsumerWidget {
  const new();

  static const List<(AppTheme, String)> _choices = [
    (AppTheme.light, 'Light'),
    (AppTheme.dark, 'Dark'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final selected = ref.watch(appThemeProvider);

    return Semantics(
      label: 'Theme',
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (theme, label) in _choices)
              _ThemeChoice(
                label: label,
                isSelected: theme == selected,
                onTap: () => ref.read(appThemeProvider.notifier).select(theme),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const new({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(AppRadius.md);

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      button: true,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : null,
          borderRadius: shape,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Container(
            height: 26,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
