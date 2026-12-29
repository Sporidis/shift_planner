import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';

/// The button that removes what the dialog edits, e.g. Delete or Archive:
/// red and on the left in a dialog, an icon in the top bar on a phone.
class DialogDangerAction {
  const new({
    required this.label,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.key,
  });

  /// On the button in a dialog: "Delete".
  final String label;

  /// On the icon on a phone, where there is no label: "Delete shift".
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  /// For tests, on the button in both layouts.
  final Key? key;
}

/// The frame both editing dialogs share: title and close at the top, the
/// body, then Cancel and Save at the bottom. On a phone it fills the
/// screen instead, with Save in the top bar, as Material does for
/// full-screen dialogs.
class AppDialogFrame extends StatelessWidget {
  const new({
    required this.title,
    required this.width,
    required this.wideBody,
    required this.phoneBody,
    required this.saveButton,
    this.footNote,
    this.dangerAction,
    super.key,
  });

  /// "New shift" or "Edit employee".
  final String title;

  /// Of the dialog on a wide screen. A fixed width, not AlertDialog's
  /// measuring: a body with LayoutBuilders can't be measured in advance.
  final double width;

  /// Scrolls between the title and the buttons, with its own padding.
  final Widget wideBody;

  /// Scrolls under the top bar on a phone, padded by the frame.
  final Widget phoneBody;
  final Widget saveButton;

  /// A short line next to the buttons, or under the body on a phone.
  final String? footNote;

  /// `null` when there is nothing to remove yet, e.g. a new shift.
  final DialogDangerAction? dangerAction;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    return isWide ? _dialog(context) : _fullScreen(context);
  }

  Widget _dialog(BuildContext context) {
    return Dialog(
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s6,
                AppSpace.s3,
                AppSpace.s3,
                AppSpace.s3,
              ),
              child: _TitleBar(title),
            ),
            const Divider(height: 1),
            Flexible(child: SingleChildScrollView(child: wideBody)),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s6,
                AppSpace.s3,
                AppSpace.s4,
                AppSpace.s3,
              ),
              child: Row(
                spacing: AppSpace.s2,
                children: [
                  // Away from Save, so it isn't hit by mistake.
                  if (dangerAction case final action?)
                    TextButton.icon(
                      key: action.key,
                      onPressed: action.onPressed,
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      icon: Icon(action.icon),
                      label: Text(action.label),
                    ),
                  Expanded(
                    child: footNote == null
                        ? const SizedBox.shrink()
                        : _FootNote(footNote!),
                  ),
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text('Cancel'),
                  ),
                  saveButton,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fullScreen(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(title),
          actions: [
            if (dangerAction case final action?)
              IconButton(
                key: action.key,
                tooltip: action.tooltip,
                onPressed: action.onPressed,
                icon: Icon(action.icon),
              ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpace.s3),
              child: saveButton,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpace.s4),
          children: [
            phoneBody,
            if (footNote case final note?) ...[
              const SizedBox(height: AppSpace.s4),
              _FootNote(note),
            ],
          ],
        ),
      ),
    );
  }
}

/// The dialog's [title] and a close button.
class _TitleBar extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
    );
  }
}

class _FootNote extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}
