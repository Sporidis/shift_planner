import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/database/guard_write.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/data/mappers/absence_mapper.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/repositories/absence_repository.dart';

/// The drift version of [AbsenceRepository].
final class DriftAbsenceRepository implements AbsenceRepository {
  const new(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Absence>> watchBetween(DateTime from, DateTime to) {
    // Overlap: ends after [from] and starts before [to].
    final query = _db.select(_db.absences)
      ..where((a) => a.end.isBiggerThanValue(from))
      ..where((a) => a.start.isSmallerThanValue(to))
      ..orderBy([
        (a) => OrderingTerm(expression: a.start),
        (a) => OrderingTerm(expression: a.id),
      ]);
    return query.watch().map((rows) => rows.map(absenceFromRow).toList());
  }

  @override
  Future<Result<void>> save(Absence absence) => guardWrite(
    () => _db
        .into(_db.absences)
        .insertOnConflictUpdate(absenceToCompanion(absence)),
  );

  @override
  Future<Result<void>> delete(String id) => guardWrite(
    () => (_db.delete(_db.absences)..where((a) => a.id.equals(id))).go(),
  );
}
