import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/repositories/person_repository.dart';

/// A stand-in for the database: writes down who it is asked to save, and
/// answers [saveResult].
class RecordingPersonRepository implements PersonRepository {
  new({this.saveResult = const Ok(null)});

  final Result<void> saveResult;

  /// Everyone it was asked to save, in order.
  final saved = <Person>[];

  @override
  Future<Result<void>> save(Person person) async {
    saved.add(person);
    return saveResult;
  }

  // Nothing that uses this fake archives or reads people back.
  @override
  Future<Result<void>> archive(String id, DateTime at) async => const Ok(null);

  @override
  Future<Result<void>> restore(String id) async => const Ok(null);

  @override
  Stream<List<Person>> watchAll() => const Stream.empty();

  @override
  Stream<List<Person>> watchActive() => const Stream.empty();
}
