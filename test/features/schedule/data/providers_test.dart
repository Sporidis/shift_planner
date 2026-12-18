import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/data/providers.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_absence_repository.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_shift_repository.dart';

import '../../../helpers/test_container.dart';

void main() {
  test('shiftRepositoryProvider gives the drift repository', () {
    final (:container, db: _) = createTestContainer();

    expect(
      container.read(shiftRepositoryProvider),
      isA<DriftShiftRepository>(),
    );
  });

  test('absenceRepositoryProvider gives the drift repository', () {
    final (:container, db: _) = createTestContainer();

    expect(
      container.read(absenceRepositoryProvider),
      isA<DriftAbsenceRepository>(),
    );
  });
}
