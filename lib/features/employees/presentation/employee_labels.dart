import 'package:shift_planner/features/employees/domain/entities/person.dart';

/// "Sales" or "Baker", under a person's name.
String jobLabel(JobFunction job) => switch (job) {
  JobFunction.seller => 'Sales',
  JobFunction.baker => 'Baker',
};
