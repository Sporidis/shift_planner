import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/rule_message_list.dart';

const _overlap = RuleViolation(rule: RuleId.overlap, severity: Severity.block);
const _student = RuleViolation(
  rule: RuleId.studentWeekday,
  severity: Severity.warn,
);

void main() {
  Future<void> pumpList(WidgetTester tester, List<RuleViolation> violations) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: RuleMessageList(violations: violations),
          ),
        ),
      ),
    );
  }

  Color? textColorOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

  ColorScheme schemeOf(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(RuleMessageList))).colorScheme;

  testWidgets('says what each broken rule is', (tester) async {
    await pumpList(tester, [_student, _overlap]);

    expect(find.text(ruleMessage(RuleId.studentWeekday)), findsOneWidget);
    expect(find.text(ruleMessage(RuleId.overlap)), findsOneWidget);
  });

  testWidgets('puts what blocks saving first', (tester) async {
    await pumpList(tester, [_student, _overlap]);
    double topOf(RuleId rule) =>
        tester.getTopLeft(find.text(ruleMessage(rule))).dy;

    expect(topOf(RuleId.overlap), lessThan(topOf(RuleId.studentWeekday)));
  });

  testWidgets('writes what blocks in the error color', (tester) async {
    await pumpList(tester, [_overlap]);

    expect(
      textColorOf(tester, ruleMessage(RuleId.overlap)),
      schemeOf(tester).error,
    );
  });

  testWidgets('writes a warning as normal text', (tester) async {
    await pumpList(tester, [_student]);

    expect(
      textColorOf(tester, ruleMessage(RuleId.studentWeekday)),
      schemeOf(tester).onSurface,
    );
  });

  testWidgets('shows nothing when no rule is broken', (tester) async {
    await pumpList(tester, const []);

    expect(find.byType(Text), findsNothing);
  });

  testWidgets('is announced again when it changes', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpList(tester, [_student]);

    expect(
      tester.getSemantics(find.byType(RuleMessageList)),
      containsSemantics(isLiveRegion: true),
    );
    semantics.dispose();
  });
}
