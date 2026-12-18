import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer.test());

  Session? session() => container.read(authProvider);
  AuthNotifier auth() => container.read(authProvider.notifier);

  test('starts signed out', () {
    expect(session(), isNull);
  });

  test('signs in as the manager', () {
    auth().signInAsManager();

    expect(session()?.role, Role.manager);
    expect(session()?.personId, isNull);
  });

  test('signs in as an employee', () {
    auth().signInAsEmployee('lien');

    expect(session()?.role, Role.employee);
    expect(session()?.personId, 'lien');
  });

  test('signs out', () {
    auth()
      ..signInAsManager()
      ..signOut();

    expect(session(), isNull);
  });
}
