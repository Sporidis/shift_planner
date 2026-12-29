import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/widgets/page_entrance.dart';

void main() {
  const counterKey = Key('counter');

  Future<void> pumpPage(
    WidgetTester tester,
    int page, {
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: PageEntrance(
            page: page,
            child: const _Counter(key: counterKey),
          ),
        ),
      ),
    );
  }

  /// How far the page has faded in: its own fade, not the route's.
  double opacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .descendant(
              of: find.byType(PageEntrance),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  testWidgets('shows the first page at once', (tester) async {
    await pumpPage(tester, 0);

    expect(opacity(tester), 1);
  });

  testWidgets('fades a newly chosen page in', (tester) async {
    await pumpPage(tester, 0);

    await pumpPage(tester, 1);
    await tester.pump(AppMotion.medium ~/ 4);

    expect(opacity(tester), lessThan(1));

    await tester.pumpAndSettle();

    expect(opacity(tester), 1);
  });

  testWidgets('keeps the page and its state', (tester) async {
    await pumpPage(tester, 0);
    await tester.tap(find.byKey(counterKey));
    await tester.pump();

    await pumpPage(tester, 1);
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('is there at once with less motion', (tester) async {
    await pumpPage(tester, 0, disableAnimations: true);

    await pumpPage(tester, 1, disableAnimations: true);
    await tester.pump();

    expect(opacity(tester), 1);
  });
}

/// Counts taps: shows whether the page kept its state.
class _Counter extends StatefulWidget {
  const new({super.key});

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  var _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _taps++),
    child: Text('$_taps'),
  );
}
