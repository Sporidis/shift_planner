import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';

import 'sample_week_grid.dart';

/// For tests that pump the whole app: the schedule shows a hand-made week
/// instead of opening the real database.
final List<Override> appTestOverrides = [
  weekGridProvider.overrideWith((ref) async => emptyWeekGrid()),
];
