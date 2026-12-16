import 'package:drift/drift.dart';

@DataClassName('LocationRow')
class Locations extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  TextColumn get type => text()(); // 'shop' | 'bakehouse'
  TextColumn get colorKey => text()(); // LocationColor name
  TextColumn get personInChargeId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PersonRow')
class People extends Table {
  TextColumn get id => text()();
  TextColumn get firstName => text()();
  TextColumn get lastName => text()();
  TextColumn get jobFunction => text()(); // 'baker' | 'seller'
  RealColumn get contractHours => real()();
  TextColumn get homeLocationId => text().references(Locations, #id)();
  BoolColumn get isStudent => boolean().withDefault(const Constant(false))();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Opening hours per location per weekday. A missing row means closed.
@DataClassName('OpeningHoursRow')
class OpeningHoursTable extends Table {
  @override
  String get tableName => 'opening_hours';

  TextColumn get locationId => text().references(Locations, #id)();

  /// 1 = Monday … 7 = Sunday, same as DateTime.weekday.
  // Drift reads this getter at build time; the generated column replaces it.
  // ignore: recursive_getters
  IntColumn get weekday => integer().check(weekday.isBetweenValues(1, 7))();

  /// Minutes since midnight, e.g. 420 for 07:00.
  IntColumn get opensAtMinutes => integer()();
  IntColumn get closesAtMinutes => integer()();

  @override
  Set<Column> get primaryKey => {locationId, weekday};
}

@DataClassName('ClosureRow')
class Closures extends Table {
  TextColumn get locationId => text().references(Locations, #id)();
  DateTimeColumn get date => dateTime()();
  TextColumn get reason => text().nullable()(); // Optional reason for closure

  @override
  Set<Column> get primaryKey => {locationId, date};
}

@DataClassName('ShiftRow')
class Shifts extends Table {
  TextColumn get id => text()();
  TextColumn get personId => text().references(People, #id)();
  TextColumn get locationId => text().references(Locations, #id)();
  DateTimeColumn get start => dateTime()();
  DateTimeColumn get end => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AbsenceRow')
class Absences extends Table {
  TextColumn get id => text()();
  TextColumn get personId => text().references(People, #id)();
  DateTimeColumn get start => dateTime()();
  DateTimeColumn get end => dateTime()();
  TextColumn get type => text()();
  TextColumn get reason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
