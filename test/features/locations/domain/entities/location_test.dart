import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

void main() {
  Location buildLocation({LocationType type = LocationType.shop}) => Location(
    id: 'loc1',
    name: 'Brugge Centrum',
    type: type,
    color: LocationColor.blue,
  );

  group('Location', () {
    test('has no lead by default', () {
      expect(buildLocation().personInChargeId, isNull);
    });

    test('isShop is true for a shop', () {
      expect(buildLocation().isShop, isTrue);
    });

    test('isShop is false for a bakehouse', () {
      expect(buildLocation(type: LocationType.bakehouse).isShop, isFalse);
    });

    test('toString lists all fields', () {
      expect(
        buildLocation().assignLead('p1').toString(),
        'Location(id: loc1, name: Brugge Centrum, type: LocationType.shop, '
        'color: LocationColor.blue, personInChargeId: p1)',
      );
    });
  });

  group('Location lead', () {
    test('assignLead sets the person in charge', () {
      expect(buildLocation().assignLead('p1').personInChargeId, 'p1');
    });

    test('assignLead replaces an existing lead', () {
      final location = buildLocation().assignLead('p1').assignLead('p2');

      expect(location.personInChargeId, 'p2');
    });

    test('removeLead clears the person in charge', () {
      final location = buildLocation().assignLead('p1').removeLead();

      expect(location.personInChargeId, isNull);
    });

    test('assignLead and removeLead keep all other fields', () {
      final location = buildLocation();

      expect(location.assignLead('p1').removeLead(), location);
    });
  });

  group('Location.copyWith', () {
    test('without arguments returns an equal location', () {
      final location = buildLocation();

      expect(location.copyWith(), location);
    });

    test('replaces only the given fields', () {
      final copy = buildLocation().copyWith(
        name: 'Gent',
        type: LocationType.bakehouse,
        color: LocationColor.red,
      );

      expect(copy.id, 'loc1');
      expect(copy.name, 'Gent');
      expect(copy.type, LocationType.bakehouse);
      expect(copy.color, LocationColor.red);
    });

    test('keeps the person in charge', () {
      final copy = buildLocation().assignLead('p1').copyWith(name: 'Gent');

      expect(copy.personInChargeId, 'p1');
    });
  });

  group('Location equality', () {
    test('locations with the same fields are equal and share a hashCode', () {
      final a = buildLocation().assignLead('p1');
      final b = buildLocation().assignLead('p1');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('locations with a different field are not equal', () {
      final location = buildLocation();

      expect(location, isNot(location.copyWith(id: 'loc2')));
      expect(location, isNot(location.copyWith(name: 'Gent')));
      expect(location, isNot(location.copyWith(type: LocationType.bakehouse)));
      expect(location, isNot(location.copyWith(color: LocationColor.red)));
      expect(location, isNot(location.assignLead('p1')));
    });
  });
}
