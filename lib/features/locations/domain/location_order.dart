import 'package:shift_planner/features/locations/domain/entities/location.dart';

/// Shops first, then the bakehouse, each by name: the order the app shows
/// locations in everywhere.
List<Location> locationsInOrder(Iterable<Location> locations) {
  int byName(Location first, Location second) =>
      first.name.compareTo(second.name);
  return [
    ...locations.where((location) => location.isShop).toList()..sort(byName),
    ...locations.where((location) => !location.isShop).toList()..sort(byName),
  ];
}
