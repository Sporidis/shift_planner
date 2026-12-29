import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/utils/hours.dart';

void main() {
  group('hoursLabel', () {
    test('drops .0 on whole hours', () {
      expect(hoursLabel(38), '38');
    });

    test('keeps one decimal otherwise', () {
      expect(hoursLabel(37.5), '37.5');
    });
  });
}
