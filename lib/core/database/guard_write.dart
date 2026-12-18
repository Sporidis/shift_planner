import 'package:shift_planner/core/result.dart';

/// Runs a database write and turns its failures into a [Result].
///
/// Constraint failures become a [Conflict] the UI can explain; any other
/// [Exception] becomes [Unexpected]. Errors (bugs such as a `TypeError`)
/// are not caught on purpose, so they surface instead of hiding.
///
/// SQLite reports constraint failures with the same text on every
/// platform, which is why they are recognised by their message.
Future<Result<void>> guardWrite(Future<void> Function() write) async {
  try {
    await write();
    return const Ok(null);
  } on Exception catch (error) {
    final message = error.toString();
    if (message.contains('FOREIGN KEY constraint failed')) {
      return const Err(Conflict('A linked person or location does not exist.'));
    }
    if (message.contains('CHECK constraint failed')) {
      return const Err(
        Conflict('A value is not allowed, such as an end before its start.'),
      );
    }
    return Err(Unexpected(error));
  }
}
