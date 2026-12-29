import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_labels.dart';

void main() {
  test('names both jobs', () {
    expect(jobLabel(JobFunction.seller), 'Sales');
    expect(jobLabel(JobFunction.baker), 'Baker');
  });
}
