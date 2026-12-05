import 'package:meta/meta.dart';
import 'package:shift_planner/core/theme/location_color.dart';

enum LocationType { shop, bakehouse }

@immutable
final class Location {
  const new({
    required this.id,
    required this.name,
    required this.type,
    required this.color,
    this.personInChargeId,
  });

  final String id;
  final String name;
  final LocationType type;
  final LocationColor color;
  final String? personInChargeId;

  Location copyWith({
    String? id,
    String? name,
    LocationType? type,
    LocationColor? color,
  }) {
    return Location(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      color: color ?? this.color,
      personInChargeId: personInChargeId,
    );
  }

  /// Assigns a lead to this location.
  ///
  /// Returns a new [Location] instance with the specified lead.
  Location assignLead(String personInChargeId) => Location(
    id: id,
    name: name,
    type: type,
    color: color,
    personInChargeId: personInChargeId,
  );

  /// Removes the lead from this location.
  ///
  /// Returns a new [Location] instance without a lead.
  Location removeLead() =>
      Location(id: id, name: name, type: type, color: color);

  bool get isShop => type == LocationType.shop;

  @override
  bool operator ==(Object other) =>
      other is Location &&
      other.id == id &&
      other.name == name &&
      other.type == type &&
      other.color == color &&
      other.personInChargeId == personInChargeId;

  @override
  int get hashCode => Object.hash(id, name, type, color, personInChargeId);

  @override
  String toString() {
    return 'Location(id: $id, name: $name, type: $type, '
        'color: $color, personInChargeId: $personInChargeId)';
  }
}
