import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_badge.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_cell.dart';

void main() {
  group('initialsOf', () {
    test('takes the first letter of first and last name', () {
      expect(initialsOf('Tom Peeters'), 'TP');
    });

    test('takes at most two letters', () {
      expect(initialsOf('Jonas De Smet'), 'JD');
    });

    test('skips words that start lower case', () {
      expect(initialsOf('Eva van den Berg'), 'EB');
    });

    test('copes with extra spaces', () {
      expect(initialsOf(' Lien  Maes '), 'LM');
    });
  });

  group('hoursLabel', () {
    test('drops .0 on whole hours', () {
      expect(hoursLabel(38), '38');
    });

    test('keeps one decimal otherwise', () {
      expect(hoursLabel(37.5), '37.5');
    });
  });

  /// Shows a cell 252 px wide, like the timeline's first column.
  Future<void> pumpCell(
    WidgetTester tester, {
    String name = 'Tom Peeters',
    double scheduled = 32,
    double contract = 38,
    LocationColor? leadColor,
    bool isStudent = false,
    AppTheme theme = AppTheme.light,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(theme),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 252,
              child: PersonCell(
                name: name,
                jobLabel: 'Sales',
                scheduled: scheduled,
                contract: contract,
                leadColor: leadColor,
                isStudent: isStudent,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The color [text] is actually drawn in.
  Color? textColorOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

  /// The fill of the round avatar.
  Color? avatarFill(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(PersonCell),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    return (box.decoration as BoxDecoration).color;
  }

  AppTokens tokensOf(WidgetTester tester) =>
      AppTokens.of(tester.element(find.byType(PersonCell)));

  testWidgets('shows the name, initials, job and hours', (tester) async {
    await pumpCell(tester);

    expect(find.text('Tom Peeters'), findsOneWidget);
    expect(find.text('TP'), findsOneWidget);
    expect(find.text('Sales'), findsOneWidget);
    expect(find.text('32 / 38 h'), findsOneWidget);
  });

  group('badge', () {
    testWidgets('is Lead for a lead', (tester) async {
      await pumpCell(tester, leadColor: LocationColor.blue);

      expect(find.text('Lead'), findsOneWidget);
    });

    testWidgets('is Student for a student', (tester) async {
      await pumpCell(tester, isStudent: true);

      expect(find.text('Student'), findsOneWidget);
    });

    testWidgets('is only Lead for a lead who studies', (tester) async {
      await pumpCell(tester, leadColor: LocationColor.blue, isStudent: true);

      expect(find.byType(PersonBadge), findsOneWidget);
      expect(find.text('Lead'), findsOneWidget);
    });

    testWidgets('is not there for anyone else', (tester) async {
      await pumpCell(tester);

      expect(find.byType(PersonBadge), findsNothing);
    });
  });

  group('hours', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('turn warn when over contract in ${theme.name}', (
        tester,
      ) async {
        await pumpCell(tester, scheduled: 40, theme: theme);

        expect(textColorOf(tester, '40 / 38 h'), tokensOf(tester).warnText);
      });
    }

    testWidgets('stay quiet when exactly on contract', (tester) async {
      await pumpCell(tester, scheduled: 38);

      expect(textColorOf(tester, '38 / 38 h'), tokensOf(tester).faint);
    });
  });

  group('avatar', () {
    testWidgets('is filled with the location color for a lead', (
      tester,
    ) async {
      await pumpCell(tester, leadColor: LocationColor.blue);

      expect(
        avatarFill(tester),
        tokensOf(tester).location(LocationColor.blue).dot,
      );
    });

    testWidgets('stays quiet for everyone else', (tester) async {
      await pumpCell(tester);
      final scheme = Theme.of(
        tester.element(find.byType(PersonCell)),
      ).colorScheme;

      expect(avatarFill(tester), scheme.surfaceContainerHighest);
    });
  });

  testWidgets('cuts a long name off instead of overflowing', (tester) async {
    await pumpCell(
      tester,
      name: 'Alexandra Vandenbroucke-Verstraeten',
      scheduled: 37.5,
      leadColor: LocationColor.amber,
    );

    // An overflow would be reported as an exception by the test framework.
    expect(tester.takeException(), isNull);
    expect(find.text('37.5 / 38 h'), findsOneWidget);
  });
}
