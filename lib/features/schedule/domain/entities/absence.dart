import 'package:meta/meta.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Why someone is unavailable.
enum AbsenceType { sick, leave, exam, other }

/// A period in which a person cannot be scheduled.
@immutable
final class Absence {
  const new({
    required this.id,
    required this.personId,
    required this.start,
    required this.end,
    required this.type,
    this.reason,
  });

  final String id;
  final String personId;
  final DateTime start;
  final DateTime end;
  final AbsenceType type;
  final String? reason;

  /// Whether this absence and [shift] share any moment in time.
  ///
  /// An absence that ends exactly when the shift starts does not overlap.
  bool overlaps(Shift shift) =>
      start.isBefore(shift.end) && shift.start.isBefore(end);

  Absence copyWith({
    String? id,
    String? personId,
    DateTime? start,
    DateTime? end,
    AbsenceType? type,
    String? reason,
  }) {
    return Absence(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      start: start ?? this.start,
      end: end ?? this.end,
      type: type ?? this.type,
      reason: reason ?? this.reason,
    );
  }

  /// A copy without a reason.
  Absence withoutReason() =>
      Absence(id: id, personId: personId, start: start, end: end, type: type);

  @override
  bool operator ==(Object other) =>
      other is Absence &&
      other.id == id &&
      other.personId == personId &&
      other.start == start &&
      other.end == end &&
      other.type == type &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(id, personId, start, end, type, reason);

  @override
  String toString() {
    return 'Absence('
        'id: $id, personId: $personId, start: $start, '
        'end: $end, type: $type, reason: $reason)';
  }
}
