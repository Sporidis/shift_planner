import 'package:meta/meta.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// The facts behind a violation, so the UI can say who, when and how much
/// instead of only which rule broke.
///
/// Sealed: a `switch` over a detail must handle every kind, so a new kind
/// cannot be forgotten in the messages.
@immutable
sealed class ViolationDetail {
  const new();
}

/// The person's existing [shift] that this shift clashes with: they
/// overlap, or there is too little rest between them.
final class ConflictingShift extends ViolationDetail {
  const new(this.shift);

  final Shift shift;

  @override
  String toString() => 'ConflictingShift(${shift.id})';
}

/// An amount of time on the wrong side of a limit: a shift that is too
/// short or too long, or more hours than the contract.
final class TimeLimit extends ViolationDetail {
  const new({required this.actual, required this.limit});

  final Duration actual;
  final Duration limit;

  @override
  String toString() => 'TimeLimit($actual, limit: $limit)';
}

/// The person is absent during the shift.
final class DuringAbsence extends ViolationDetail {
  const new(this.absence);

  final Absence absence;

  @override
  String toString() => 'DuringAbsence(${absence.id})';
}
