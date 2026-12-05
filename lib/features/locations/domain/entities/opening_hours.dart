import 'package:meta/meta.dart';

@immutable
final class OpeningHours {
  const new({
    required this.locationId,
    required this.weekday,
    required this.opensAt,
    required this.closesAt,
  }) : assert(
         weekday >= DateTime.monday && weekday <= DateTime.sunday,
         'weekday must be 1 (Monday) to 7 (Sunday)',
       );

  final String locationId;

  /// 1 = Monday … 7 = Sunday, same as [DateTime.weekday].
  final int weekday;

  /// Time since midnight, e.g. `Duration(hours: 7)` for 07:00.
  final Duration opensAt;
  final Duration closesAt;

  OpeningHours copyWith({
    String? locationId,
    int? weekday,
    Duration? opensAt,
    Duration? closesAt,
  }) {
    return OpeningHours(
      locationId: locationId ?? this.locationId,
      weekday: weekday ?? this.weekday,
      opensAt: opensAt ?? this.opensAt,
      closesAt: closesAt ?? this.closesAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OpeningHours &&
      other.locationId == locationId &&
      other.weekday == weekday &&
      other.opensAt == opensAt &&
      other.closesAt == closesAt;

  @override
  int get hashCode => Object.hash(locationId, weekday, opensAt, closesAt);

  @override
  String toString() {
    return 'OpeningHours('
        'locationId: $locationId, weekday: $weekday, '
        'opensAt: $opensAt, closesAt: $closesAt)';
  }
}
