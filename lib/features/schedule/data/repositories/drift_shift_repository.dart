import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/database/guard_write.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/data/mappers/shift_mapper.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/repositories/shift_repository.dart';

/// The drift version of [ShiftRepository].
final class DriftShiftRepository implements ShiftRepository {
  const new(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Shift>> watchBetween(DateTime from, DateTime to) {
    final query = _db.select(_db.shifts)
      ..where((s) => s.start.isBiggerOrEqualValue(from))
      ..where((s) => s.start.isSmallerThanValue(to))
      ..orderBy([
        (s) => OrderingTerm(expression: s.start),
        (s) => OrderingTerm(expression: s.id),
      ]);
    return query.watch().map((rows) => rows.map(shiftFromRow).toList());
  }

  @override
  Future<Result<void>> save(Shift shift) => guardWrite(
    () => _db.into(_db.shifts).insertOnConflictUpdate(shiftToCompanion(shift)),
  );

  @override
  Future<Result<void>> delete(String id) => guardWrite(
    () => (_db.delete(_db.shifts)..where((s) => s.id.equals(id))).go(),
  );
}
