import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/widgets/app_dialog_frame.dart';

void main() {
  const dangerKey = Key('danger');

  /// Shows a frame in a window [width] pixels wide; [onDanger] null
  /// leaves the danger button out.
  Future<void> pumpFrameAt(
    WidgetTester tester,
    double width, {
    VoidCallback? onDanger,
    String? footNote,
  }) async {
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: AppDialogFrame(
          title: 'Edit shift',
          width: 600,
          wideBody: const Text('Wide body'),
          phoneBody: const Text('Phone body'),
          saveButton: FilledButton(onPressed: () {}, child: const Text('Save')),
          footNote: footNote,
          dangerAction: onDanger == null
              ? null
              : DialogDangerAction(
                  key: dangerKey,
                  label: 'Delete',
                  tooltip: 'Delete shift',
                  icon: Icons.delete_outline,
                  onPressed: onDanger,
                ),
        ),
      ),
    );
  }

  group('on a wide screen', () {
    testWidgets('is a dialog with the title, body, foot note and buttons', (
      tester,
    ) async {
      await pumpFrameAt(tester, 1200, footNote: '1 problem to fix');

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Edit shift'), findsOneWidget);
      expect(find.text('Wide body'), findsOneWidget);
      expect(find.text('Phone body'), findsNothing);
      expect(find.text('1 problem to fix'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('shows the danger button with its label', (tester) async {
      var pressed = 0;
      await pumpFrameAt(tester, 1200, onDanger: () => pressed++);

      expect(find.text('Delete'), findsOneWidget);
      await tester.tap(find.byKey(dangerKey));

      expect(pressed, 1);
    });

    testWidgets('leaves the danger button out when there is none', (
      tester,
    ) async {
      await pumpFrameAt(tester, 1200);

      expect(find.byKey(dangerKey), findsNothing);
    });
  });

  group('on a phone', () {
    testWidgets('fills the screen, with Save in the top bar', (tester) async {
      await pumpFrameAt(tester, 400, footNote: 'Brings Tom to 8 / 16 h');

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Phone body'), findsOneWidget);
      expect(find.text('Wide body'), findsNothing);
      expect(find.text('Brings Tom to 8 / 16 h'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Save')),
        findsOneWidget,
      );
    });

    testWidgets('shows the danger button as an icon with a tooltip', (
      tester,
    ) async {
      await pumpFrameAt(tester, 400, onDanger: () {});

      expect(find.byTooltip('Delete shift'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
    });
  });
}
