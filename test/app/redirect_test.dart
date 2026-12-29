import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/app/router.dart';
import 'package:shift_planner/app/routes.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';

void main() {
  const manager = Session.manager();
  const employee = Session.employee('lien');

  group('signed out', () {
    test('goes to login from any page', () {
      expect(redirectFor(null, Routes.schedule), Routes.login);
      expect(redirectFor(null, Routes.myShifts), Routes.login);
    });

    test('may stay on login', () {
      expect(redirectFor(null, Routes.login), isNull);
    });

    test('goes to login from home', () {
      expect(redirectFor(null, Routes.home), Routes.login);
    });
  });

  group('manager', () {
    test('leaves login for the schedule', () {
      expect(redirectFor(manager, Routes.login), Routes.schedule);
    });

    test('may open the manager pages', () {
      const pages = [Routes.schedule, Routes.employees, Routes.locations];
      for (final page in pages) {
        expect(redirectFor(manager, page), isNull, reason: page);
      }
    });

    test('is sent back from my shifts', () {
      expect(redirectFor(manager, Routes.myShifts), Routes.schedule);
    });
  });

  group('lead', () {
    const lead = Session.lead('tom');

    test('leaves login for the schedule, like the manager', () {
      expect(redirectFor(lead, Routes.login), Routes.schedule);
    });

    test('may plan the schedule', () {
      expect(redirectFor(lead, Routes.schedule), isNull);
    });

    test('is sent back from my shifts', () {
      expect(redirectFor(lead, Routes.myShifts), Routes.schedule);
    });
  });

  group('employee', () {
    test('leaves login for their own shifts', () {
      expect(redirectFor(employee, Routes.login), Routes.myShifts);
    });

    test('is sent back from the manager pages', () {
      for (final page in [
        Routes.schedule,
        Routes.employees,
        Routes.locations,
      ]) {
        expect(redirectFor(employee, page), Routes.myShifts, reason: page);
      }
    });

    test('may stay on their own shifts', () {
      expect(redirectFor(employee, Routes.myShifts), isNull);
    });
  });

  test('home sends each role to their start page', () {
    expect(redirectFor(manager, Routes.home), Routes.schedule);
    expect(redirectFor(employee, Routes.home), Routes.myShifts);
  });
}
