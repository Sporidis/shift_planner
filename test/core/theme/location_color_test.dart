import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';

void main() {
  group('LocationColor.fromKey', () {
    test('parses every known key', () {
      for (final color in LocationColor.values) {
        expect(LocationColor.fromKey(color.name), color);
      }
    });

    test('falls back to slate for an unknown key', () {
      expect(LocationColor.fromKey('orange'), LocationColor.slate);
    });

    test('falls back to slate for a missing key', () {
      expect(LocationColor.fromKey(null), LocationColor.slate);
    });
  });
}
