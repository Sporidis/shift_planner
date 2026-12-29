import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';

import '../../../helpers/sample_week_grid.dart';

/// [day] days after the sample Monday, at midnight.
DateTime _day(int day) =>
    DateTime(sampleMonday.year, sampleMonday.month, sampleMonday.day + day);

void main() {
  group('personChoices', () {
    // Sample week: Tom works Tuesday 07-15 in Gent and has an exam on
    // Thursday; Lien works Wednesday 14-18; Pieter bakes on Monday.
    List<PersonChoice> choicesOn(int day, {String locationId = 'gent'}) =>
        personChoices(
          schedule: sampleContext(),
          day: _day(day),
          locationId: locationId,
        );

    PersonChoice choiceOf(List<PersonChoice> choices, String personId) =>
        choices.singleWhere((choice) => choice.person.id == personId);

    test('says who is free, working or absent that day', () {
      final tuesday = choicesOn(1);
      final thursday = choicesOn(3);

      expect(choiceOf(tuesday, 'lien').availability, Availability.free);
      expect(choiceOf(tuesday, 'tom').availability, Availability.working);
      expect(choiceOf(thursday, 'tom').availability, Availability.absent);
    });

    test('says what someone does that day', () {
      expect(choiceOf(choicesOn(1), 'tom').status, '07-15 Gent');
      expect(choiceOf(choicesOn(1), 'lien').status, 'Free');
      expect(choiceOf(choicesOn(3), 'tom').status, 'Exam');
    });

    test('puts the free people first, the absent last', () {
      final thursday = choicesOn(3);

      expect(thursday.first.availability, Availability.free);
      expect(thursday.last.person.id, 'tom');
    });

    test("puts the location's own people before the others", () {
      // Lien and Pieter are both free on Tuesday; Lien works in Gent.
      final tuesday = choicesOn(1);

      expect(tuesday.map((choice) => choice.person.id), [
        'lien',
        'pieter',
        'tom',
      ]);
    });

    test('adds up what someone is planned for in the week', () {
      final tom = choiceOf(choicesOn(0), 'tom');

      expect(tom.weekHours, const Duration(hours: 8));
    });

    test('leaves out who was archived', () {
      final schedule = sampleContext();
      final withLienArchived = ScheduleContext(
        weekStart: schedule.weekStart,
        locations: schedule.locations,
        people: {
          ...schedule.people,
          'lien': schedule.people['lien']!.archive(DateTime(2026, 12)),
        },
        shifts: schedule.shifts,
        absences: schedule.absences,
      );

      final choices = personChoices(
        schedule: withLienArchived,
        day: _day(1),
        locationId: 'gent',
      );

      expect(
        choices.map((choice) => choice.person.id),
        isNot(contains('lien')),
      );
    });

    test('knows who leads a location, for the avatar color', () {
      final choices = choicesOn(0);

      expect(choiceOf(choices, 'tom').leadColor, LocationColor.blue);
      expect(choiceOf(choices, 'lien').leadColor, isNull);
    });
  });

  group('dayChoices', () {
    List<DayChoice> daysOf(String personId) => dayChoices(
      schedule: sampleContext(),
      personId: personId,
      locationId: 'gent',
      days: [for (var day = 0; day < 7; day++) _day(day)],
    );

    test('marks the days someone works, in that location color', () {
      final tom = daysOf('tom');

      expect(tom[1].workColor, LocationColor.blue);
      expect(tom[0].workColor, isNull);
    });

    test('marks the days someone is absent', () {
      final tom = daysOf('tom');

      expect(tom[3].isAbsent, isTrue);
      expect(tom[1].isAbsent, isFalse);
    });

    test('marks the days the location is closed', () {
      // The sample week has no opening hours: Gent is closed every day.
      expect(daysOf('tom').every((day) => day.isClosed), isTrue);
    });

    test('says each day in words for screen readers', () {
      expect(
        daysOf('tom')[1].semanticLabel,
        'Tuesday 15 December, works 07:00 to 15:00 in Gent, Gent closed',
      );
    });
  });
}
