import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/utils/dates.dart';

final selectedWeekProvider = NotifierProvider<SelectedWeek, DateTime>(
  SelectedWeek.new,
);

class SelectedWeek extends Notifier<DateTime> {
  @override
  DateTime build() => mondayOf(DateTime.now());

  void next() => state = _plusDays(7);
  void previous() => state = _plusDays(-7);

  /// Back to the current week.
  void today() => show(DateTime.now());

  /// Jumps to the week that contains [date], e.g. from a date picker.
  void show(DateTime date) => state = mondayOf(date);

  DateTime _plusDays(int days) =>
      DateTime(state.year, state.month, state.day + days);
}
