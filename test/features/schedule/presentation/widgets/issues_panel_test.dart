import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/issues_panel.dart';

/// Lien, a student, works on Wednesday.
const _lienOnWednesday = GridIssue(
  violation: RuleViolation(
    rule: RuleId.studentWeekday,
    severity: Severity.warn,
    shiftId: 's-lien',
  ),
  context: 'Wed 16 · Lien',
  message: 'Lien is a student and normally works weekends only.',
);

void main() {
  Future<void> pumpPanel(
    WidgetTester tester,
    List<GridIssue> issues, {
    void Function(GridIssue issue)? onIssueTap,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: IssuesPanel(issues: issues, onIssueTap: onIssueTap),
        ),
      ),
    );
  }

  testWidgets('shows when and who, and what is wrong', (tester) async {
    await pumpPanel(tester, [_lienOnWednesday]);

    expect(find.text('Wed 16 · Lien'), findsOneWidget);
    expect(
      find.text('Lien is a student and normally works weekends only.'),
      findsOneWidget,
    );
  });

  testWidgets('says so when there is nothing to fix', (tester) async {
    await pumpPanel(tester, const []);

    expect(
      find.text('Nothing to fix. Every shop is covered and no rule is broken.'),
      findsOneWidget,
    );
  });

  testWidgets('reports the tapped issue', (tester) async {
    GridIssue? tapped;
    await pumpPanel(tester, [
      _lienOnWednesday,
    ], onIssueTap: (issue) => tapped = issue);

    await tester.tap(find.text('Wed 16 · Lien'));

    expect(tapped, _lienOnWednesday);
  });

  testWidgets('tells a blocking issue apart without color', (tester) async {
    const overlap = GridIssue(
      violation: RuleViolation(rule: RuleId.overlap, severity: Severity.block),
      context: 'Tue 15 · Tom',
      message: 'Overlaps another shift.',
    );
    await pumpPanel(tester, [overlap, _lienOnWednesday]);

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });
}
