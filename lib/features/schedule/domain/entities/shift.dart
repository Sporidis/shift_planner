import 'package:meta/meta.dart';

/// One person working at one location for a period of time.
///
/// A shift may cross midnight (a baker starting at 22:00), so [start] and
/// [end] are full date-times, not times of day.
@immutable
final class Shift {
  const new({
    required this.id,
    required this.personId,
    required this.locationId,
    required this.start,
    required this.end,
  });

  final String id;
  final String personId;
  final String locationId;
  final DateTime start;
  final DateTime end;

  /// How long the shift lasts.
  Duration get duration => end.difference(start);

  /// The calendar day the shift starts on, at midnight. A night shift
  /// belongs to the day it starts.
  DateTime get day => DateTime(start.year, start.month, start.day);

  /// Whether [neighbour] is a different shift of the same person at the
  /// same location that ends exactly where this one starts, or starts
  /// exactly where this one ends. Such shifts are really one shift.
  bool touches(Shift neighbour) =>
      neighbour.id != id &&
      neighbour.personId == personId &&
      neighbour.locationId == locationId &&
      (neighbour.end == start || neighbour.start == end);

  /// Whether this shift and [other] share any moment in time.
  ///
  /// Touching shifts (one ends at 12:00, the next starts at 12:00) do not
  /// overlap.
  bool overlaps(Shift other) =>
      start.isBefore(other.end) && other.start.isBefore(end);

  Shift copyWith({
    String? id,
    String? personId,
    String? locationId,
    DateTime? start,
    DateTime? end,
  }) {
    return Shift(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      locationId: locationId ?? this.locationId,
      start: start ?? this.start,
      end: end ?? this.end,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Shift &&
      other.id == id &&
      other.personId == personId &&
      other.locationId == locationId &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(id, personId, locationId, start, end);

  @override
  String toString() => 'Shift($id, $personId @ $locationId, $start-$end)';
}
