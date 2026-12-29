import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/widgets/skeleton.dart';

void main() {
  Future<void> pumpShimmer(
    WidgetTester tester, {
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: const Shimmer(
            child: Column(
              children: [
                SkeletonBlock(width: 80),
                SkeletonBlock.circle(size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('says "Loading" to a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpShimmer(tester);

    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('sweeps a light over the blocks', (tester) async {
    await pumpShimmer(tester);

    expect(find.byType(ShaderMask), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('keeps them still with less motion', (tester) async {
    await pumpShimmer(tester, disableAnimations: true);

    expect(find.byType(ShaderMask), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('makes a round block for an avatar', (tester) async {
    await pumpShimmer(tester, disableAnimations: true);

    expect(tester.getSize(find.byType(SkeletonBlock).last), const Size(26, 26));
  });
}
