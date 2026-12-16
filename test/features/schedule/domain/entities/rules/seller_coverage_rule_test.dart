import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/seller_coverage_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

void main() {
  const rule = SellerCoverageRule();

  final monday = DateTime(2026, 12, 7);

  const shop = Location(
    id: 'shop1',
    name: 'Shop 1',
    type: LocationType.shop,
    color: LocationColor.blue,
  );
  const otherShop = Location(
    id: 'shop2',
    name: 'Shop 2',
    type: LocationType.shop,
    color: LocationColor.green,
  );
  const bakehouse = Location(
    id: 'bake',
    name: 'Bakehouse',
    type: LocationType.bakehouse,
    color: LocationColor.amber,
  );

  const seller = Person(
    id: 'seller',
    firstName: 'Lien',
    lastName: 'Maes',
    jobFunction: JobFunction.seller,
    contractHours: 16,
    homeLocationId: 'shop1',
  );
  const baker = Person(
    id: 'baker',
    firstName: 'Tom',
    lastName: 'Claes',
    jobFunction: JobFunction.baker,
    contractHours: 38,
    homeLocationId: 'bake',
  );

  /// Opening hours for [locationId] on [weekdays] only (07:00–18:00).
  List<OpeningHours> openOn(String locationId, List<int> weekdays) => [
    for (final weekday in weekdays)
      OpeningHours(
        locationId: locationId,
        weekday: weekday,
        opensAt: const Duration(hours: 7),
        closesAt: const Duration(hours: 18),
      ),
  ];

  /// A shift of [personId] on [weekday] of that week, 08:00–16:00.
  Shift shiftOn(
    int weekday, {
    required String personId,
    String locationId = 'shop1',
    String id = 's1',
  }) {
    final start = DateTime(2026, 12, 6 + weekday, 8);
    return Shift(
      id: id,
      personId: personId,
      locationId: locationId,
      start: start,
      end: start.add(const Duration(hours: 8)),
    );
  }

  /// The fixed world, plus what this test adds.
  ScheduleContext world({
    List<OpeningHours> openingHours = const [],
    List<Shift> shifts = const [],
    List<Closure> closures = const [],
  }) {
    return ScheduleContext(
      weekStart: monday,
      people: {seller.id: seller, baker.id: baker},
      locations: {
        shop.id: shop,
        otherShop.id: otherShop,
        bakehouse.id: bakehouse,
      },
      openingHours: openingHours,
      shifts: shifts,
      closures: closures,
    );
  }

  test('warns when an open shop has no seller on a day', () {
    final violations = rule.check(
      world(openingHours: openOn(shop.id, [DateTime.tuesday])),
    );

    expect(violations, hasLength(1));
    expect(violations.single.rule, RuleId.noSellerCoverage);
    expect(violations.single.severity, Severity.warn);
    expect(violations.single.locationId, shop.id);
    expect(violations.single.date, DateTime(2026, 12, 8));
    expect(violations.single.shiftId, isNull);
  });

  test('allows a day with one seller in the shop', () {
    final violations = rule.check(
      world(
        openingHours: openOn(shop.id, [DateTime.tuesday]),
        shifts: [shiftOn(DateTime.tuesday, personId: seller.id)],
      ),
    );

    expect(violations, isEmpty);
  });

  test('warns when only a baker works in an open shop', () {
    final violations = rule.check(
      world(
        openingHours: openOn(shop.id, [DateTime.tuesday]),
        shifts: [shiftOn(DateTime.tuesday, personId: baker.id)],
      ),
    );

    expect(violations, hasLength(1));
  });

  test('ignores days the shop is closed (no opening hours)', () {
    expect(rule.check(world()), isEmpty);
  });

  test('ignores a day with a closure', () {
    final violations = rule.check(
      world(
        openingHours: openOn(shop.id, [DateTime.tuesday]),
        closures: [
          Closure(
            locationId: shop.id,
            date: DateTime(2026, 12, 8),
            reason: 'Inventory',
          ),
        ],
      ),
    );

    expect(violations, isEmpty);
  });

  test('ignores the bakehouse', () {
    final violations = rule.check(
      world(openingHours: openOn(bakehouse.id, [DateTime.tuesday])),
    );

    expect(violations, isEmpty);
  });

  test('does not count a seller working at another shop', () {
    final violations = rule.check(
      world(
        openingHours: openOn(shop.id, [DateTime.tuesday]),
        shifts: [
          shiftOn(
            DateTime.tuesday,
            personId: seller.id,
            locationId: otherShop.id,
          ),
        ],
      ),
    );

    expect(violations, hasLength(1));
    expect(violations.single.locationId, shop.id);
  });

  test('does not count a seller working on another day', () {
    final violations = rule.check(
      world(
        openingHours: openOn(shop.id, [DateTime.tuesday]),
        shifts: [shiftOn(DateTime.wednesday, personId: seller.id)],
      ),
    );

    expect(violations, hasLength(1));
  });

  test('treats a shift of an unknown person as no seller', () {
    final violations = rule.check(
      world(
        openingHours: openOn(shop.id, [DateTime.tuesday]),
        shifts: [shiftOn(DateTime.tuesday, personId: 'ghost')],
      ),
    );

    expect(violations, hasLength(1));
  });

  test('returns one violation per uncovered shop', () {
    final violations = rule.check(
      world(
        openingHours: [
          ...openOn(shop.id, [DateTime.tuesday]),
          ...openOn(otherShop.id, [DateTime.tuesday]),
        ],
      ),
    );

    expect(
      violations.map((violation) => violation.locationId),
      unorderedEquals([shop.id, otherShop.id]),
    );
  });

  test('returns one violation per uncovered day', () {
    final violations = rule.check(
      world(
        openingHours: openOn(shop.id, [DateTime.tuesday, DateTime.wednesday]),
      ),
    );

    expect(
      violations.map((violation) => violation.date),
      unorderedEquals([DateTime(2026, 12, 8), DateTime(2026, 12, 9)]),
    );
  });

  test('returns nothing without a weekStart', () {
    expect(rule.check(const ScheduleContext()), isEmpty);
  });
}
