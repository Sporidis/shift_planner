import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';

// Demo data for Bakkerij De Korenaar: one bakehouse and three shops.
//
// Written as plain companions (not domain entities) so `core` does not
// import from `features`. The mapper tests guarantee these strings match
// the enums ('shop', 'seller', ...); the seed test checks the whole week
// against the planning rules.

/// Location ids, also used by tests.
abstract final class SeedIds {
  static const bakehouse = 'loc-bakehouse';
  static const gent = 'loc-gent';
  static const melle = 'loc-melle';
  static const destelbergen = 'loc-destelbergen';
}

/// Fills an empty database with the demo bakery, for the week starting at
/// [weekStart] (a Monday at midnight).
///
/// The week has exactly two deliberate warnings, so the issues panel is
/// never empty in a demo:
/// - Lien, a student, works on Wednesday;
/// - Destelbergen has no seller on Thursday.
Future<void> seed(AppDatabase db, {required DateTime weekStart}) async {
  /// [day] 0 = Monday … 6 = Sunday of the seeded week, at [hour]:[minute].
  DateTime at(int day, int hour, [int minute = 0]) => DateTime(
    weekStart.year,
    weekStart.month,
    weekStart.day + day,
    hour,
    minute,
  );

  ShiftsCompanion shift(
    String personId,
    String locationId,
    int day,
    int from,
    int to,
  ) => ShiftsCompanion.insert(
    id: 's-$personId-$day',
    personId: personId,
    locationId: locationId,
    start: at(day, from),
    end: at(day, to),
  );

  OpeningHoursTableCompanion open(
    String locationId,
    int weekday,
    int from,
    int to,
  ) => OpeningHoursTableCompanion.insert(
    locationId: locationId,
    weekday: weekday,
    opensAtMinutes: from * 60,
    closesAtMinutes: to * 60,
  );

  const shops = [SeedIds.gent, SeedIds.melle, SeedIds.destelbergen];

  await db.batch((batch) {
    // 1. Locations, without a lead: the leads do not exist yet.
    batch.insertAll(db.locations, [
      LocationsCompanion.insert(
        id: SeedIds.bakehouse,
        name: 'Bakehouse',
        type: 'bakehouse',
        colorKey: 'amber',
      ),
      LocationsCompanion.insert(
        id: SeedIds.gent,
        name: 'Gent',
        type: 'shop',
        colorKey: 'blue',
      ),
      LocationsCompanion.insert(
        id: SeedIds.melle,
        name: 'Melle',
        type: 'shop',
        colorKey: 'green',
      ),
      LocationsCompanion.insert(
        id: SeedIds.destelbergen,
        name: 'Destelbergen',
        type: 'shop',
        colorKey: 'purple',
      ),
    ]);

    // 2. People.
    PeopleCompanion person(
      String id,
      String firstName,
      String lastName,
      String jobFunction,
      double contractHours,
      String homeLocationId, {
      bool isStudent = false,
    }) => PeopleCompanion.insert(
      id: id,
      firstName: firstName,
      lastName: lastName,
      jobFunction: jobFunction,
      contractHours: contractHours,
      homeLocationId: homeLocationId,
      isStudent: Value(isStudent),
    );

    batch.insertAll(db.people, [
      person('sarah', 'Sarah', 'Claes', 'seller', 38, SeedIds.gent),
      person('tom', 'Tom', 'Peeters', 'seller', 38, SeedIds.gent),
      person('an', 'An', 'Wouters', 'seller', 24, SeedIds.gent),
      person(
        'lien',
        'Lien',
        'Maes',
        'seller',
        16,
        SeedIds.gent,
        isStudent: true,
      ),
      person('jonas', 'Jonas', 'De Smet', 'seller', 38, SeedIds.melle),
      person('eva', 'Eva', 'Janssens', 'seller', 24, SeedIds.melle),
      person('noor', 'Noor', 'Vermeulen', 'seller', 38, SeedIds.destelbergen),
      person('ines', 'Ines', 'Mertens', 'seller', 20, SeedIds.destelbergen),
      person('pieter', 'Pieter', 'Willems', 'baker', 38, SeedIds.bakehouse),
      person('bram', 'Bram', 'Jacobs', 'baker', 38, SeedIds.bakehouse),
      person('kobe', 'Kobe', 'Dubois', 'baker', 30, SeedIds.bakehouse),
    ]);

    // 3. Now that people exist, give each location its lead.
    const leads = {
      SeedIds.bakehouse: 'pieter',
      SeedIds.gent: 'tom',
      SeedIds.melle: 'jonas',
      SeedIds.destelbergen: 'noor',
    };
    for (final MapEntry(key: locationId, value: personId) in leads.entries) {
      batch.update(
        db.locations,
        LocationsCompanion(personInChargeId: Value(personId)),
        where: (l) => l.id.equals(locationId),
      );
    }

    // 4. Opening hours. Shops: Monday closed, Tue–Sat 07–18, Sun 07–13.
    //    Bakehouse: Mon–Sat 03–21, Sunday closed.
    batch
      ..insertAll(db.openingHoursTable, [
        for (final shop in shops) ...[
          for (
            var weekday = DateTime.tuesday;
            weekday <= DateTime.saturday;
            weekday++
          )
            open(shop, weekday, 7, 18),
          open(shop, DateTime.sunday, 7, 13),
        ],
        for (
          var weekday = DateTime.monday;
          weekday <= DateTime.saturday;
          weekday++
        )
          open(SeedIds.bakehouse, weekday, 3, 21),
      ])
      // 5. Closures: Christmas and New Year for every location. Always
      //    after the seeded week: a closure inside it would block shifts.
      ..insertAll(db.closures, [
        for (final location in [SeedIds.bakehouse, ...shops]) ...[
          ClosuresCompanion.insert(
            locationId: location,
            date: DateTime(weekStart.year + 1, 12, 25),
            reason: 'Christmas',
          ),
          ClosuresCompanion.insert(
            locationId: location,
            date: DateTime(weekStart.year + 2),
            reason: 'New Year',
          ),
        ],
      ])
      // 6. One week of shifts. Day 0 = Monday. Every open shop-day has a
      //    seller, except Destelbergen on Thursday (day 3).
      ..insertAll(db.shifts, [
        // Gent: Tom (lead), An, and Lien the student.
        for (final day in [1, 2, 3, 4]) shift('tom', SeedIds.gent, day, 7, 15),
        shift('tom', SeedIds.gent, 6, 7, 13),
        shift('an', SeedIds.gent, 1, 10, 18),
        shift('an', SeedIds.gent, 5, 7, 15),
        shift('lien', SeedIds.gent, 2, 14, 18), // deliberate: student weekday
        shift('lien', SeedIds.gent, 5, 10, 18),

        // Melle: Jonas (lead) and Eva.
        for (final day in [1, 2, 3, 4])
          shift('jonas', SeedIds.melle, day, 7, 15),
        shift('jonas', SeedIds.melle, 6, 7, 13),
        shift('eva', SeedIds.melle, 3, 10, 18),
        shift('eva', SeedIds.melle, 5, 7, 15),

        // Destelbergen: Noor (lead) and Ines. Nobody on Thursday.
        for (final day in [1, 2, 4, 5])
          shift('noor', SeedIds.destelbergen, day, 7, 15),
        shift('ines', SeedIds.destelbergen, 5, 10, 18),
        shift('ines', SeedIds.destelbergen, 6, 7, 13),

        // Bakehouse: early bakers, at least 11 h rest between shifts.
        for (final day in [0, 1, 2, 3])
          shift('pieter', SeedIds.bakehouse, day, 3, 11),
        shift('pieter', SeedIds.bakehouse, 4, 3, 9),
        shift('bram', SeedIds.bakehouse, 0, 11, 19),
        shift('bram', SeedIds.bakehouse, 1, 11, 19),
        shift('bram', SeedIds.bakehouse, 4, 3, 11),
        shift('bram', SeedIds.bakehouse, 5, 3, 11),
        shift('kobe', SeedIds.bakehouse, 2, 11, 19),
        shift('kobe', SeedIds.bakehouse, 3, 11, 19),
        shift('kobe', SeedIds.bakehouse, 5, 11, 17),
      ])
      // 7. An absence that does not clash with any shift: Eva has an exam
      //    on Wednesday.
      ..insert(
        db.absences,
        AbsencesCompanion.insert(
          id: 'a-eva-exam',
          personId: 'eva',
          start: at(2, 0),
          end: at(3, 0),
          type: 'exam',
          reason: const Value('Exam'),
        ),
      );
  });
}
