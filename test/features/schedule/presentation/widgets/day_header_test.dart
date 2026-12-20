import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_header.dart';

/// Monday 14 December 2026.
final _monday = DateTime(2026, 12, 14);

ShopCoverage _gent(Coverage coverage) =>
    (name: 'Gent', color: LocationColor.blue, coverage: coverage);

ShopCoverage _melle(Coverage coverage) =>
    (name: 'Melle', color: LocationColor.green, coverage: coverage);

void main() {
  group('coverageNote', () {
    test('is empty when every shop is covered', () {
      expect(
        coverageNote([_gent(Coverage.covered), _melle(Coverage.covered)]),
        '',
      );
    });

    test('counts one gap', () {
      expect(
        coverageNote([_gent(Coverage.gap), _melle(Coverage.covered)]),
        '1 gap',
      );
    });

    test('counts more gaps', () {
      expect(
        coverageNote([_gent(Coverage.gap), _melle(Coverage.gap)]),
        '2 gaps',
      );
    });

    test('counts closed shops', () {
      expect(
        coverageNote([_gent(Coverage.closed), _melle(Coverage.covered)]),
        '1 closed',
      );
    });

    test('puts a gap before a closed shop', () {
      expect(
        coverageNote([_gent(Coverage.gap), _melle(Coverage.closed)]),
        '1 gap',
      );
    });

    test('says Shops closed when all are closed', () {
      expect(
        coverageNote([_gent(Coverage.closed), _melle(Coverage.closed)]),
        'Shops closed',
      );
    });

    test('is empty without any shops', () {
      expect(coverageNote([]), '');
    });
  });

  group('coverageDescription', () {
    test('says every open shop is covered', () {
      expect(
        coverageDescription([_gent(Coverage.covered), _melle(Coverage.closed)]),
        'Every open shop is covered',
      );
    });

    test('names the shops without sales staff', () {
      expect(
        coverageDescription([_gent(Coverage.gap), _melle(Coverage.gap)]),
        'No sales staff in Gent, Melle',
      );
    });

    test('says Shops closed when all are closed', () {
      expect(coverageDescription([_gent(Coverage.closed)]), 'Shops closed');
    });
  });

  /// Shows one day header, 160 px wide like a day column.
  Future<void> pumpHeader(
    WidgetTester tester, {
    List<ShopCoverage> coverage = const [],
    AppTheme theme = AppTheme.light,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(theme),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              child: DayHeader(date: _monday, coverage: coverage),
            ),
          ),
        ),
      ),
    );
  }

  /// Every round thing the header draws: the covered dots and gap rings.
  Finder circles() => find.descendant(
    of: find.byType(DayHeader),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    ),
  );

  BoxDecoration decorationOf(WidgetTester tester, Finder finder) =>
      tester.widget<DecoratedBox>(finder).decoration as BoxDecoration;

  Color? textColorOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

  AppTokens tokensOf(WidgetTester tester) =>
      AppTokens.of(tester.element(find.byType(DayHeader)));

  testWidgets('shows the day and date', (tester) async {
    await pumpHeader(tester);

    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
  });

  group('dots', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('fill a covered shop with its color in ${theme.name}', (
        tester,
      ) async {
        await pumpHeader(
          tester,
          coverage: [_gent(Coverage.covered)],
          theme: theme,
        );

        expect(
          decorationOf(tester, circles()).color,
          tokensOf(tester).location(LocationColor.blue).dot,
        );
      });
    }

    testWidgets('draw a warn ring, not a fill, for a gap', (tester) async {
      await pumpHeader(tester, coverage: [_gent(Coverage.gap)]);
      final ring = decorationOf(tester, circles());

      expect(ring.color, isNull);
      expect((ring.border! as Border).top.color, tokensOf(tester).warn);
    });

    testWidgets('draw no circle for a closed shop', (tester) async {
      await pumpHeader(
        tester,
        coverage: [_gent(Coverage.covered), _melle(Coverage.closed)],
      );

      expect(circles(), findsOneWidget);
    });

    testWidgets('are left out when all shops are closed', (tester) async {
      await pumpHeader(
        tester,
        coverage: [_gent(Coverage.closed), _melle(Coverage.closed)],
      );

      expect(circles(), findsNothing);
      expect(find.text('Shops closed'), findsOneWidget);
    });
  });

  group('note', () {
    testWidgets('is warn colored for a gap', (tester) async {
      await pumpHeader(
        tester,
        coverage: [_gent(Coverage.gap), _melle(Coverage.covered)],
      );

      expect(textColorOf(tester, '1 gap'), tokensOf(tester).warnText);
    });

    testWidgets('is quiet for a closed shop', (tester) async {
      await pumpHeader(
        tester,
        coverage: [_gent(Coverage.closed), _melle(Coverage.covered)],
      );

      expect(textColorOf(tester, '1 closed'), tokensOf(tester).faint);
    });
  });

  testWidgets('explains the coverage in a tooltip', (tester) async {
    await pumpHeader(tester, coverage: [_melle(Coverage.gap)]);

    expect(find.byTooltip('No sales staff in Melle'), findsOneWidget);
  });

  testWidgets('centres 06 on its hour of the timeline', (tester) async {
    await pumpHeader(tester);
    final header = tester.getRect(find.byType(DayHeader));
    // The header's content starts 8 px in and is 8 px narrower on each side.
    final contentWidth = header.width - 16;
    final expected =
        header.left +
        8 +
        contentWidth * TimelineAxis.fraction(const Duration(hours: 6));

    expect(tester.getCenter(find.text('06')).dx, closeTo(expected, 0.5));
    expect(find.text('12'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
  });

  testWidgets('keeps the same height with or without dots', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppTheme.light),
        home: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 160,
                child: DayHeader(
                  key: const Key('closed'),
                  date: _monday,
                  coverage: [_gent(Coverage.closed)],
                ),
              ),
              SizedBox(
                width: 160,
                child: DayHeader(
                  key: const Key('open'),
                  date: _monday,
                  coverage: [_gent(Coverage.covered)],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const Key('closed'))).height,
      tester.getSize(find.byKey(const Key('open'))).height,
    );
  });
}
