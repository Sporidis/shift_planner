import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/data/mappers/shift_mapper.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/repositories/shift_repository.dart';

final class DriftShiftRepository implements ShiftRepository {
  new(this._db);

  final AppDatabase _db;

  @override
  Future<Result<void>> delete(String id) async {
    try {
      await (_db.delete(_db.shifts)..where((s) => s.id.equals(id))).go();
      return const Ok(null);
    } on Object catch (e) {
      return Err(Unexpected(e));
    }
  }

  @override
  Future<Result<void>> save(Shift shift) async {
    try {
      await _db.into(_db.shifts).insert(shiftToCompanion(shift));
      return const Ok(null);
    } on Object catch (e) {
      return Err(Unexpected(e));
    }
  }

  @override
  Stream<List<Shift>> watchBetween(DateTime from, DateTime to) {
    final query = _db.select(_db.shifts)
      ..where(
        (s) =>
            s.start.isBiggerOrEqualValue(from) &
            s.end.isSmallerOrEqualValue(to),
      )
      ..orderBy([
        (s) => OrderingTerm(expression: s.start),
        (s) => OrderingTerm(expression: s.end),
      ]);
    return query.watch().map((rows) => rows.map(shiftFromRow).toList());
  }
}
