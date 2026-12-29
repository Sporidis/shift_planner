import 'package:meta/meta.dart';

/// The outcome of an operation that can fail in an expected way.
///
/// Sealed: a `switch` on a [Result] must handle both [Ok] and [Err], so a
/// caller cannot forget the failure case.
@immutable
sealed class Result<T> {
  const new();

  /// Whether this is an [Ok].
  bool get isOk => this is Ok<T>;
}

/// A success, carrying [value]. For `Result<void>`, use `const Ok(null)`.
final class Ok<T> extends Result<T> {
  const new(this.value);

  final T value;

  @override
  // Ignores the type argument, so `Ok(null)` equals `Ok<void>(null)`.
  bool operator ==(Object other) => other is Ok && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

/// A failure, carrying why it failed.
final class Err<T> extends Result<T> {
  const new(this.failure);

  final Failure failure;

  @override
  bool operator ==(Object other) => other is Err && other.failure == failure;

  @override
  int get hashCode => Object.hash(Err, failure);

  @override
  String toString() => 'Err($failure)';
}

/// Why something failed, in terms the UI can act on.
@immutable
sealed class Failure {
  const new();
}

/// The thing to change does not exist (anymore).
final class NotFound extends Failure {
  const new();

  @override
  bool operator ==(Object other) => other is NotFound;

  @override
  int get hashCode => (NotFound).hashCode;

  @override
  String toString() => 'NotFound()';
}

/// The data breaks a rule of the store, such as a missing person or
/// location.
final class Conflict extends Failure {
  const new(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      other is Conflict && other.message == message;

  @override
  int get hashCode => Object.hash(Conflict, message);

  @override
  String toString() => 'Conflict($message)';
}

/// Signing in did not work: the email or the password is wrong. Which of
/// the two is never said, so nobody can find out which emails exist.
final class WrongCredentials extends Failure {
  const new();

  @override
  bool operator ==(Object other) => other is WrongCredentials;

  @override
  int get hashCode => (WrongCredentials).hashCode;

  @override
  String toString() => 'WrongCredentials()';
}

/// Anything else: a bug, or (in V2) the network.
final class Unexpected extends Failure {
  const new(this.error);

  final Object error;

  @override
  bool operator ==(Object other) => other is Unexpected && other.error == error;

  @override
  int get hashCode => Object.hash(Unexpected, error);

  @override
  String toString() => 'Unexpected($error)';
}
