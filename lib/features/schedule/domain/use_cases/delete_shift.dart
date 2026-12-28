import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/use_case.dart';
import 'package:shift_planner/features/schedule/domain/repositories/shift_repository.dart';

/// Takes a shift out of the schedule, by its id.
///
/// Thin on purpose: the page only knows use cases, never a repository, so
/// deleting goes through one too, like saving.
final class DeleteShift implements UseCase<String, void> {
  const new({required this.repository});

  final ShiftRepository repository;

  /// Removes the shift with [shiftId]. Succeeds when it is already gone.
  @override
  Future<Result<void>> call(String shiftId) => repository.delete(shiftId);
}
