import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/repositories/shift_repository.dart';
import 'package:shift_planner/features/schedule/domain/use_cases/save_shift.dart';

/// A stand-in for the database: writes down what it is asked to do, and
/// answers [saveResult] and [deleteResult].
///
/// SaveShift only tells the repository what to do, so checking what it was
/// told is enough; whether Drift really stores it is the repository's own
/// test.
class _RecordingRepository implements ShiftRepository {
  new({this.saveResult = const Ok(null), this.deleteResult = const Ok(null)});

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

  // Not used by SaveShift, but part of the interface.
  @override
  Stream<List<Shift>> watchBetween(DateTime from, DateTime to) =>
      const Stream.empty();
}

/// A shift of Tom on Tue 15 Dec 2026 from [from] to [to] (hours).
Shift _shift(String id, int from, int to) => Shift(
  id: id,
  personId: 'tom',
  locationId: 'gent',
  start: DateTime(2026, 12, 15, from),
  end: DateTime(2026, 12, 15, to),
);

/// 12-15 fills the gap between 07-12 and 15-18: saved as one shift 07-18,
/// under the morning's id, and the evening shift goes.
JoinedShift _gapFiller() => joinTouchingShifts(_shift('draft', 12, 15), [
  _shift('morning', 7, 12),
  _shift('evening', 15, 18),
]);

void main() {
  late _RecordingRepository repository;
  late SaveShift saveShift;

  // A fixed id instead of a random uuid, so the tests can check it.
  setUp(() {
    repository = _RecordingRepository();
    saveShift = SaveShift(repository: repository, newId: () => 'new-id');
  });

  test('gives a new shift a real id before saving it', () async {
    final draft = JoinedShift(
      shift: _shift('draft', 7, 13),
      joinedShifts: const [],
    );

    final result = await saveShift(SaveShiftInput(draft, isNew: true));

    expect(repository.saved.single.id, 'new-id');
    expect(result, Ok(_shift('new-id', 7, 13)));
  });

  test('saves a joined shift under the id of the shift it joined', () async {
    final morning = _shift('morning', 7, 15);
    final joined = joinTouchingShifts(_shift('draft', 15, 17), [morning]);

    await saveShift(SaveShiftInput(joined, isNew: false));

    expect(repository.saved.single.id, 'morning');
    expect(repository.saved.single.end.hour, 17);
  });

  test('never asks for a new id for a shift that already exists', () async {
    saveShift = SaveShift(
      repository: repository,
      newId: () => fail('an existing shift must keep its id'),
    );
    final joined = joinTouchingShifts(_shift('draft', 15, 17), [
      _shift('morning', 7, 15),
    ]);

    await saveShift(SaveShiftInput(joined, isNew: false));

    expect(repository.saved.single.id, 'morning');
  });

  test('removes nothing when the shift joined nothing', () async {
    final draft = JoinedShift(
      shift: _shift('draft', 7, 13),
      joinedShifts: const [],
    );

    await saveShift(SaveShiftInput(draft, isNew: true));

    expect(repository.deleted, isEmpty);
  });

  test('removes the shifts a joined shift replaces', () async {
    await saveShift(SaveShiftInput(_gapFiller(), isNew: false));

    expect(repository.saved.single.id, 'morning');
    expect(repository.deleted, ['evening']);
  });

  test('stops and gives the failure back when saving fails', () async {
    repository = _RecordingRepository(
      saveResult: const Err(Conflict('person does not exist')),
    );
    saveShift = SaveShift(repository: repository, newId: () => 'new-id');

    final result = await saveShift(SaveShiftInput(_gapFiller(), isNew: false));

    expect(result, const Err<Shift>(Conflict('person does not exist')));
    // Nothing removed: removing first and then failing to save would lose
    // a shift.
    expect(repository.deleted, isEmpty);
  });

  test('gives the failure back when removing a replaced shift fails', () async {
    repository = _RecordingRepository(
      deleteResult: const Err(Conflict('database is locked')),
    );
    saveShift = SaveShift(repository: repository, newId: () => 'new-id');

    final result = await saveShift(SaveShiftInput(_gapFiller(), isNew: false));

    // The joined shift was saved, but the manager must hear that the old
    // evening shift is still there.
    expect(result, const Err<Shift>(Conflict('database is locked')));
  });
}
