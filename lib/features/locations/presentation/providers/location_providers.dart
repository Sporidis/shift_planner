import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/locations/data/providers.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

final locationsProvider = StreamProvider<List<Location>>(
  (ref) => ref.watch(locationRepositoryProvider).watchAll(),
);

final openingHoursProvider = StreamProvider<List<OpeningHours>>(
  (ref) => ref.watch(locationRepositoryProvider).watchOpeningHours(),
);

final closuresProvider = StreamProvider<List<Closure>>(
  (ref) => ref.watch(locationRepositoryProvider).watchClosures(),
);
