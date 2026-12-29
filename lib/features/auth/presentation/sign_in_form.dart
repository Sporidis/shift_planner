/// Roughly an email: something, an @, something, a dot, something. The
/// server, once there is one, decides what really exists.
final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// What is wrong with the sign-in form before it is sent, or `null` when
/// it can be: one message for both fields, as in the design.
String? signInFormError({required String email, required String password}) =>
    _emailPattern.hasMatch(email.trim()) && password.isNotEmpty
    ? null
    : 'Enter your email and password.';
