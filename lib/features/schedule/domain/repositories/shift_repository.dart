import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Where shifts are stored. The app only knows this interface.
abstract interface class ShiftRepository {
  /// Shifts that start in [from, to): [from] included, [to] excluded.
  /// Emits again after every change.
  Stream<List<Shift>> watchBetween(DateTime from, DateTime to);

  /// Inserts [shift], or replaces it when a shift with its id exists.
  ///
  /// Fails with [Conflict] when its person or location does not exist.
  Future<Result<void>> save(Shift shift);

  /// Removes the shift with [id]. Succeeds when it does not exist.
  Future<Result<void>> delete(String id);
}
