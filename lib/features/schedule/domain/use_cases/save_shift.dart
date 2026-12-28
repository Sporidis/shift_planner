import 'package:meta/meta.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/use_case.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/repositories/shift_repository.dart';

/// Puts a shift from the shift dialog into the schedule: joined with the
/// shifts it touches, and with a real id when it is new.
final class SaveShift implements UseCase<SaveShiftInput, Shift> {
  const new({required this.repository, required this.newId});

  final ShiftRepository repository;

  /// Makes the id of a new shift. A parameter, so tests can pass a fixed
  /// one instead of a random uuid.
  final String Function() newId;

  /// Saves [input]'s shift: a new one gets an id first, and the shifts it
  /// replaced are removed. Saves before it removes, so a failure halfway
  /// leaves one shift too many rather than one too few. Gives back the
  /// shift as it was saved, or the first failure.
  @override
  Future<Result<Shift>> call(SaveShiftInput input) async {
    final joined = input.joined;
    final isNew = input.isNew;
    final shift = isNew ? joined.shift.copyWith(id: newId()) : joined.shift;

    if (await repository.save(shift) case Err(:final failure)) {
      return Err(failure);
    }
    for (final replacedId in joined.replacedIds) {
      if (await repository.delete(replacedId) case Err(:final failure)) {
        return Err(failure);
      }
    }
    return Ok(shift);
  }
}

/// What [SaveShift] needs: the shift from the dialog, and whether it is
/// new.
@immutable
final class SaveShiftInput {
  const new(this.joined, {required this.isNew});

  /// The shift as the dialog gives it back: joined with the shifts it
  /// touches.
  final JoinedShift joined;

  /// A new shift gets a real id; an existing one keeps its own.
  final bool isNew;
}
