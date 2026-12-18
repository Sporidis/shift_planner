import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/database/guard_write.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/employees/data/mappers/person_mapper.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/repositories/person_repository.dart';

/// The drift version of [PersonRepository].
final class DriftPersonRepository implements PersonRepository {
  const new(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Person>> watchAll() => _watchSorted(_db.select(_db.people));

  @override
  Stream<List<Person>> watchActive() =>
      _watchSorted(_db.select(_db.people)..where((p) => p.archivedAt.isNull()));

  @override
  Future<Result<void>> save(Person person) => guardWrite(
    () =>
        _db.into(_db.people).insertOnConflictUpdate(personToCompanion(person)),
  );

  @override
  Future<Result<void>> archive(String id, DateTime at) =>
      _setArchivedAt(id, at);

  @override
  Future<Result<void>> restore(String id) => _setArchivedAt(id, null);

  /// Changes only `archivedAt`; [NotFound] when no row has [id].
  Future<Result<void>> _setArchivedAt(String id, DateTime? at) async {
    var changed = 0;
    final result = await guardWrite(() async {
      changed = await (_db.update(_db.people)..where((p) => p.id.equals(id)))
          .write(PeopleCompanion(archivedAt: Value(at)));
    });
    return result.isOk && changed == 0 ? const Err(NotFound()) : result;
  }

  /// First name, then last name, then id, so the order is always the same.
  Stream<List<Person>> _watchSorted(
    SimpleSelectStatement<$PeopleTable, PersonRow> query,
  ) {
    query.orderBy([
      (p) => OrderingTerm(expression: p.firstName),
      (p) => OrderingTerm(expression: p.lastName),
      (p) => OrderingTerm(expression: p.id),
    ]);
    return query.watch().map((rows) => rows.map(personFromRow).toList());
  }
}
