import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';

import 'sample_week_grid.dart';

/// For tests that pump the whole app: the schedule shows a hand-made week
/// and the employees page an empty staff, instead of opening the real
/// database.
final List<Override> appTestOverrides = [
  weekGridProvider.overrideWith((ref) async => emptyWeekGrid()),
  allPeopleProvider.overrideWith((ref) => Stream.value(const [])),
  locationsProvider.overrideWith((ref) => Stream.value(const [])),
];
