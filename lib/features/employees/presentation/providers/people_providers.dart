import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/employees/data/providers.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';

/// Everyone, archived people included.
///
/// The schedule needs archived people too: an old week can still hold
/// their shifts, and the rules look people up by id.
final allPeopleProvider = StreamProvider<List<Person>>(
  (ref) => ref.watch(personRepositoryProvider).watchAll(),
);
