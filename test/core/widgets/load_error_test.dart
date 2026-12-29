import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/widgets/load_error.dart';

void main() {
  testWidgets('says what failed, and tries again on tap', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadError(
            message: "This week couldn't be loaded.",
            onRetry: () => retries++,
          ),
        ),
      ),
    );

    expect(find.text("This week couldn't be loaded."), findsOneWidget);

    await tester.tap(find.text('Try again'));

    expect(retries, 1);
  });
}
