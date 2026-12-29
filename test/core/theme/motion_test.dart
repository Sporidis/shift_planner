import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';

void main() {
  /// What [Motion] says under a MediaQuery that does or doesn't ask for
  /// less motion.
  Future<(bool, Duration)> motionWith(
    WidgetTester tester, {
    required bool disableAnimations,
  }) async {
    late (bool, Duration) seen;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Builder(
          builder: (context) {
            seen = (context.reducesMotion, context.motion(AppMotion.medium));
            return const SizedBox();
          },
        ),
      ),
    );
    return seen;
  }

  testWidgets('keeps the duration normally', (tester) async {
    final (reduces, duration) = await motionWith(
      tester,
      disableAnimations: false,
    );

    expect(reduces, isFalse);
    expect(duration, AppMotion.medium);
  });

  testWidgets('drops it with less motion', (tester) async {
    final (reduces, duration) = await motionWith(
      tester,
      disableAnimations: true,
    );

    expect(reduces, isTrue);
    expect(duration, Duration.zero);
  });
}
