import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shift_planner/features/auth/data/demo_accounts.dart';
import 'package:shift_planner/features/auth/domain/use_cases/sign_in.dart';
import 'package:shift_planner/features/auth/presentation/providers/sign_in_provider.dart';
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_hours_provider.dart';

import 'sample_week_grid.dart';

/// For tests that pump the whole app: the schedule shows a hand-made week
/// and the employees page an empty staff, instead of opening the real
/// database; and signing in answers at once.
final List<Override> appTestOverrides = [
  weekGridProvider.overrideWith((ref) async => emptyWeekGrid()),
  weekHoursProvider.overrideWith((ref) async => const {}),
  allPeopleProvider.overrideWith((ref) => Stream.value(const [])),
  locationsProvider.overrideWith((ref) => Stream.value(const [])),
  signInProvider.overrideWithValue(const SignIn(accounts: demoAccounts)),
];
