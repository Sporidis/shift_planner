import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';

/// Where absences are stored. The app only knows this interface.
abstract interface class AbsenceRepository {
  /// Absences that overlap [from, to): they end after [from] and start
  /// before [to]. Emits again after every change.
  Stream<List<Absence>> watchBetween(DateTime from, DateTime to);

  /// Inserts [absence], or replaces it when an absence with its id exists.
  ///
  /// Fails with [Conflict] when its person does not exist.
  Future<Result<void>> save(Absence absence);

  /// Removes the absence with [id]. Succeeds when it does not exist.
  Future<Result<void>> delete(String id);
}
