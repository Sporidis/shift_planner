import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/repositories/person_repository.dart';

/// A stand-in for the database: writes down who it is asked to save,
/// archive or restore, and answers with the results given.
class RecordingPersonRepository implements PersonRepository {
  new({
    this.saveResult = const Ok(null),
    this.archiveResult = const Ok(null),
    this.restoreResult = const Ok(null),
  });

  final Result<void> saveResult;
  final Result<void> archiveResult;
  final Result<void> restoreResult;

  /// Everyone it was asked to save, in order.
  final saved = <Person>[];

  /// Everyone it was asked to archive, and when.
  final archived = <({String id, DateTime at})>[];

  /// The ids of everyone it was asked to restore.
  final restored = <String>[];

  @override
  Future<Result<void>> save(Person person) async {
    saved.add(person);
    return saveResult;
  }

  @override
  Future<Result<void>> archive(String id, DateTime at) async {
    archived.add((id: id, at: at));
    return archiveResult;
  }

  @override
  Future<Result<void>> restore(String id) async {
    restored.add(id);
    return restoreResult;
  }

  // Nothing that uses this fake reads people back.
  @override
  Stream<List<Person>> watchAll() => const Stream.empty();

  @override
  Stream<List<Person>> watchActive() => const Stream.empty();
}
