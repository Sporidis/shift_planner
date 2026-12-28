import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/rule_message_list.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

final _overlap = RuleMessage(
  text: "Overlaps Tom's shift on Tuesday 15, 07:00-15:00 in Gent.",
  isBlocking: true,
  actions: [RuleAction(label: "Extend Tom's shift to 17:00", onPressed: () {})],
);
const _workingDay = RuleMessage(
  text: 'Tom works 11 h on Tuesday 15. At most 10 h a day.',
  isBlocking: true,
);
const _student = RuleMessage(
  text: 'Lien is a student and normally works weekends only.',
  isBlocking: false,
);
const _rest = RuleMessage(
  text:
      "Only 7 h rest after Jonas's shift on Thursday 17, 13:00-21:00 "
      'in Gent. 11 h is the minimum.',
  isBlocking: false,
);
const _overContract = RuleMessage(
  text: 'Tom has 41 h this week, 3 h over the 38 h contract.',
  isBlocking: false,
);

/// Turn messages on and off: what blocks always comes first, in the card.
@widgetbook.UseCase(name: 'Playground', type: RuleMessageList)
Widget buildRuleMessageListPlayground(BuildContext context) {
  final messages = [
    for (final (label, message) in [
      ('overlap', _overlap),
      ('working day', _workingDay),
      ('student', _student),
      ('rest', _rest),
      ('over contract', _overContract),
    ])
      if (context.knobs.boolean(
        label: label,
        initialValue: message == _overlap || message == _student,
      ))
        message,
  ];

  return SizedBox(width: 420, child: RuleMessageList(messages: messages));
}

/// Every kind at once: the longest the list gets.
@widgetbook.UseCase(name: 'Everything', type: RuleMessageList)
Widget buildRuleMessageListAll(BuildContext context) {
  return SizedBox(
    width: 420,
    child: RuleMessageList(
      messages: [_overlap, _workingDay, _student, _rest, _overContract],
    ),
  );
}
