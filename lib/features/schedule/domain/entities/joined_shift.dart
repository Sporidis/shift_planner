import 'package:meta/meta.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// A shift after joining it with the shifts it [Shift.touches]: two shifts
/// back to back at the same location become one, so the schedule never
/// shows two bars that touch, and the rules judge the whole shift.
@immutable
final class JoinedShift {
  const new({required this.shift, required this.joinedShifts});

  /// The shift as it goes into the schedule. When it joined existing
  /// shifts, it keeps the id of the earliest, so saving updates that one.
  final Shift shift;

  /// The existing shifts it was joined with, earliest first. Empty when it
  /// touched none.
  final List<Shift> joinedShifts;

  bool get isJoined => joinedShifts.isNotEmpty;

  /// The ids of the joined shifts that disappear: all but the one whose id
  /// [shift] keeps.
  Iterable<String> get replacedIds => [
    for (final joinedShift in joinedShifts)
      if (joinedShift.id != shift.id) joinedShift.id,
  ];
}

/// Joins [shift] with every shift in [existingShifts] that it touches.
JoinedShift joinTouchingShifts(Shift shift, Iterable<Shift> existingShifts) {
  final touchingShifts = existingShifts.where(shift.touches).toList()
    ..sort((first, second) => first.start.compareTo(second.start));
  if (touchingShifts.isEmpty) {
    return JoinedShift(shift: shift, joinedShifts: const []);
  }

  final allParts = [shift, ...touchingShifts];
  return JoinedShift(
    shift: shift.copyWith(
      id: touchingShifts.first.id,
      start: allParts.map((part) => part.start).reduce(_earliest),
      end: allParts.map((part) => part.end).reduce(_latest),
    ),
    joinedShifts: touchingShifts,
  );
}

DateTime _earliest(DateTime first, DateTime second) =>
    first.isBefore(second) ? first : second;

DateTime _latest(DateTime first, DateTime second) =>
    first.isAfter(second) ? first : second;
