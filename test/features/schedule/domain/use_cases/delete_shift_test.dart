import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/domain/use_cases/delete_shift.dart';

import '../../../../helpers/recording_shift_repository.dart';

void main() {
  test('removes the shift with the given id', () async {
    final repository = RecordingShiftRepository();

    final result = await DeleteShift(repository: repository)('s-tom');

    expect(result, isA<Ok<void>>());
    expect(repository.deleted, ['s-tom']);
  });

  test('gives back the failure when it cannot remove it', () async {
    final repository = RecordingShiftRepository(
      deleteResult: const Err(Conflict('database is locked')),
    );

    final result = await DeleteShift(repository: repository)('s-tom');

    expect(result, const Err<void>(Conflict('database is locked')));
  });
}
