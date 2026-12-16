import 'package:meta/meta.dart';

@immutable
final class Closure {
  const new({
    required this.locationId,
    required this.date,
    required this.reason,
  });

  final String locationId;

  /// The closed day, always at midnight (date only, no time).
  final DateTime date;
  final String reason;

  Closure copyWith({String? locationId, DateTime? date, String? reason}) {
    return Closure(
      locationId: locationId ?? this.locationId,
      date: date ?? this.date,
      reason: reason ?? this.reason,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Closure &&
      other.locationId == locationId &&
      other.date == date &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(locationId, date, reason);

  @override
  String toString() {
    return 'Closure('
        'locationId: $locationId, date: $date, reason: $reason)';
  }
}
