import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/seed.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_issues_provider.dart';

import '../../../../helpers/test_container.dart';

void main() {
  final monday = DateTime(2026, 12, 7);

  test('finds exactly the two deliberate warnings of the seed', () async {
    final (:container, :db) = createTestContainer();
    await seed(db, weekStart: monday);
    container.read(selectedWeekProvider.notifier).show(monday);

    final issues = await container.listenFuture(weekIssuesProvider.future);

    expect(
      issues.map((issue) => issue.rule),
      unorderedEquals([RuleId.studentWeekday, RuleId.noSellerCoverage]),
    );
    expect(issues.hasBlocking, isFalse);
  });

  test('provides the standard rules', () {
    final (:container, db: _) = createTestContainer();

    final engine = container.read(rulesEngineProvider);

    // Compared with the standard engine, not counted: a new rule should
    // not break this test.
    const standard = RulesEngine.standard();
    expect(engine.shiftRules, standard.shiftRules);
    expect(engine.weekRules, standard.weekRules);
  });
}
