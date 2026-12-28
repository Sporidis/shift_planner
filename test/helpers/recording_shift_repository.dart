import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/repositories/shift_repository.dart';

/// A stand-in for the database: writes down what it is asked to do, and
/// answers [saveResult] and [deleteResult].
///
/// For code that only tells the repository what to do, like SaveShift,
/// checking what it was told is enough; whether Drift really stores it is
/// the repository's own test.
class RecordingShiftRepository implements ShiftRepository {
  new({
    this.saveResult = const Ok(null),
    this.deleteResult = const Ok(null),
  });

  final Result<void> saveResult;
  final Result<void> deleteResult;

  /// Every shift it was asked to save, in order.
  final saved = <Shift>[];

  /// Every id it was asked to remove, in order.
  final deleted = <String>[];

  @override
  Future<Result<void>> save(Shift shift) async {
    saved.add(shift);
    return saveResult;
  }

  @override
  Future<Result<void>> delete(String id) async {
    deleted.add(id);
    return deleteResult;
  }

  // Nothing that uses this fake reads shifts back.
  @override
  Stream<List<Shift>> watchBetween(DateTime from, DateTime to) =>
      const Stream.empty();
}
