import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer.test());

  DateTime week() => container.read(selectedWeekProvider);
  SelectedWeek notifier() => container.read(selectedWeekProvider.notifier);

  test('starts at the Monday of the current week', () {
    expect(week(), mondayOf(DateTime.now()));
  });

  test('show jumps to the Monday of any date', () {
    notifier().show(DateTime(2026, 12, 17));

    expect(week(), DateTime(2026, 12, 14));
  });

  test('next and previous move one week, across a new year', () {
    notifier()
      ..show(DateTime(2026, 12, 28))
      ..next();
    expect(week(), DateTime(2027, 1, 4));

    notifier().previous();
    expect(week(), DateTime(2026, 12, 28));
  });

  test('next stays at midnight in the week the clocks change', () {
    notifier()
      ..show(DateTime(2027, 3, 22))
      ..next();
    expect(week(), DateTime(2027, 3, 29));
  });

  test('today goes back to the current week', () {
    notifier()
      ..show(DateTime(2020))
      ..today();

    expect(week(), mondayOf(DateTime.now()));
  });
}
