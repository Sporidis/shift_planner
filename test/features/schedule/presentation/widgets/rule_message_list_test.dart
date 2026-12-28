import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/rule_message_list.dart';

const _overlap = RuleMessage(
  text: "Overlaps Tom's shift on Tuesday 15, 07:00-15:00 in Gent.",
  isBlocking: true,
);
const _student = RuleMessage(
  text: 'Lien is a student and normally works weekends only.',
  isBlocking: false,
);

void main() {
  Future<void> pumpList(WidgetTester tester, List<RuleMessage> messages) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: RuleMessageList(messages: messages),
          ),
        ),
      ),
    );
  }

  Color? textColorOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

  ColorScheme schemeOf(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(RuleMessageList))).colorScheme;

  testWidgets('shows every message', (tester) async {
    await pumpList(tester, [_student, _overlap]);

    expect(find.text(_student.text), findsOneWidget);
    expect(find.text(_overlap.text), findsOneWidget);
  });

  testWidgets('puts what blocks saving first', (tester) async {
    await pumpList(tester, [_student, _overlap]);
    double topOf(RuleMessage message) =>
        tester.getTopLeft(find.text(message.text)).dy;

    expect(topOf(_overlap), lessThan(topOf(_student)));
  });

  testWidgets('writes what blocks in the error color', (tester) async {
    await pumpList(tester, [_overlap]);

    expect(textColorOf(tester, _overlap.text), schemeOf(tester).error);
  });

  testWidgets('writes a warning as normal text', (tester) async {
    await pumpList(tester, [_student]);

    expect(textColorOf(tester, _student.text), schemeOf(tester).onSurface);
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
      isSemantics(isLiveRegion: true),
    );
    semantics.dispose();
  });
}
