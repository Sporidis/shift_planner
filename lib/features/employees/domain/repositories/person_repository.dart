import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';

/// Where people are stored. The app only knows this interface.
abstract interface class PersonRepository {
  /// Everyone, archived or not, sorted by first name.
  /// Emits again after every change.
  Stream<List<Person>> watchAll();

  /// Only people who are not archived, sorted by first name.
  Stream<List<Person>> watchActive();

  /// Inserts [person], or replaces them when a person with their id exists.
  ///
  /// Fails with [Conflict] when their home location does not exist.
  Future<Result<void>> save(Person person);

  /// Marks the person with [id] as archived [at] that moment.
  ///
  /// Fails with [NotFound] when no person has that id.
  Future<Result<void>> archive(String id, DateTime at);

  /// Makes the person with [id] active again.
  ///
  /// Fails with [NotFound] when no person has that id.
  Future<Result<void>> restore(String id);
}
