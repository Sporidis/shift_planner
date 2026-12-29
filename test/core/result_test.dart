import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/result.dart';

/// What a screen would do with a result: one branch per case.
String describe(Result<int> result) => switch (result) {
  Ok(:final value) => 'saved $value',
  Err(failure: NotFound()) => 'gone',
  Err(failure: Conflict(:final message)) => 'conflict: $message',
  Err(failure: WrongCredentials()) => 'wrong email or password',
  Err(failure: Unexpected()) => 'something went wrong',
};

void main() {
  group('Ok', () {
    test('holds its value', () {
      expect(const Ok(3).value, 3);
    });

    test('is ok', () {
      expect(const Ok(3).isOk, isTrue);
    });

    test('equals another Ok with the same value', () {
      expect(const Ok(3), const Ok(3));
      expect(const Ok(3).hashCode, const Ok(3).hashCode);
      expect(const Ok(3), isNot(const Ok(4)));
    });

    test('supports void results', () {
      const Result<void> result = Ok(null);

      expect(result.isOk, isTrue);
    });
  });

  group('Err', () {
    test('holds its failure', () {
      expect(const Err<int>(NotFound()).failure, const NotFound());
    });

    test('is not ok', () {
      expect(const Err<int>(NotFound()).isOk, isFalse);
    });

    test('equals another Err with an equal failure', () {
      expect(
        const Err<int>(Conflict('missing person')),
        const Err<int>(Conflict('missing person')),
      );
      expect(
        const Err<int>(Conflict('a')),
        isNot(const Err<int>(Conflict('b'))),
      );
      expect(const Err<int>(NotFound()), isNot(const Ok(3)));
    });
  });

  group('Failure', () {
    test('kinds are not equal to each other', () {
      expect(const NotFound(), isNot(const Conflict('x')));
      expect(const Conflict('x'), isNot(const Unexpected('x')));
      expect(const WrongCredentials(), isNot(const NotFound()));
    });

    test('Unexpected keeps the original error', () {
      final error = StateError('boom');

      expect(Unexpected(error).error, same(error));
    });
  });

  group('switch on a result', () {
    test('reaches the Ok branch with its value', () {
      expect(describe(const Ok(7)), 'saved 7');
    });

    test('reaches the right branch for each failure', () {
      expect(describe(const Err(NotFound())), 'gone');
      expect(
        describe(const Err(Conflict('missing person'))),
        'conflict: missing person',
      );
      expect(
        describe(const Err(WrongCredentials())),
        'wrong email or password',
      );
      expect(
        describe(Err(Unexpected(StateError('boom')))),
        'something went wrong',
      );
    });
  });

  test('toString shows the case and its content', () {
    expect(const Ok(3).toString(), 'Ok(3)');
    expect(const Err<int>(NotFound()).toString(), 'Err(NotFound())');
    expect(const Conflict('x').toString(), 'Conflict(x)');
    expect(const Unexpected('x').toString(), 'Unexpected(x)');
    expect(const WrongCredentials().toString(), 'WrongCredentials()');
  });

  test('equal results and failures share a hashCode', () {
    expect(
      const Err<int>(NotFound()).hashCode,
      const Err<int>(NotFound()).hashCode,
    );
    expect(const NotFound().hashCode, const NotFound().hashCode);
    expect(const Conflict('x').hashCode, const Conflict('x').hashCode);
    expect(const Unexpected('x').hashCode, const Unexpected('x').hashCode);
    expect(
      const WrongCredentials().hashCode,
      const WrongCredentials().hashCode,
    );
  });
}
