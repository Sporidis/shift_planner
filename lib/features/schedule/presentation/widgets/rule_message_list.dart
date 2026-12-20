import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';

/// One line in a [RuleMessageList]: what is wrong, whether it stops the
/// shift from being saved, and what can be done about it.
@immutable
final class RuleMessage {
  const new({
    required this.text,
    required this.isBlocking,
    this.actions = const [],
  });

  final String text;
  final bool isBlocking;

  /// Buttons under the message, e.g. a fix.
  final List<RuleAction> actions;
}

/// A button under a rule message.
@immutable
final class RuleAction {
  const new({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

/// What the rules say about a shift: what blocks saving first, in a red
/// card, then the warnings, each with an orange dot.
///
/// Screen readers announce the list again whenever it changes.
class RuleMessageList extends StatelessWidget {
  const new({required this.messages, super.key});

  final List<RuleMessage> messages;

  @override
  Widget build(BuildContext context) {
    final blocking = [
      for (final message in messages)
        if (message.isBlocking) message,
    ];
    final warnings = [
      for (final message in messages)
        if (!message.isBlocking) message,
    ];

    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          if (blocking.isNotEmpty) _BlockingCard(blocking),
          for (final warning in warnings) _Warning(warning),
        ],
      ),
    );
  }
}

/// The messages that stop saving, together in one red card.
class _BlockingCard extends StatelessWidget {
  const new(this.messages);

  final List<RuleMessage> messages;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    final text = Theme.of(context).textTheme.bodySmall;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: error.withValues(alpha: 0.08),
        border: Border.all(color: error.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s2,
          children: [
            for (final message in messages)
              _TextWithActions(message, style: text?.copyWith(color: error)),
          ],
        ),
      ),
    );
  }
}

/// An orange dot and the warning's sentence.
class _Warning extends StatelessWidget {
  const new(this.message);

  final RuleMessage message;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodySmall;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s2,
      children: [
        Padding(
          // Lines the dot up with the middle of the first line of text.
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppTokens.of(context).warn,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: _TextWithActions(
            message,
            style: text?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// A message's sentence, with its buttons under it.
class _TextWithActions extends StatelessWidget {
  const new(this.message, {required this.style});

  final RuleMessage message;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (message.actions.isEmpty) return Text(message.text, style: style);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s2,
      children: [
        Text(message.text, style: style),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final action in message.actions)
              OutlinedButton(
                onPressed: action.onPressed,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  textStyle: Theme.of(context).textTheme.labelMedium,
                ),
                child: Text(action.label),
              ),
          ],
        ),
      ],
    );
  }
}
