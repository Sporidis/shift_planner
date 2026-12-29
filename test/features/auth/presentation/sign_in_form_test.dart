import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/auth/presentation/sign_in_form.dart';

void main() {
  String? errorFor(String email, String password) =>
      signInFormError(email: email, password: password);

  test('lets an email and a password through', () {
    expect(errorFor('sarah@dekorenaar.be', 'bakkerij123'), isNull);
  });

  test("doesn't mind spaces around the email", () {
    expect(errorFor('  sarah@dekorenaar.be ', 'bakkerij123'), isNull);
  });

  test('asks for both when either is missing', () {
    expect(errorFor('', 'bakkerij123'), 'Enter your email and password.');
    expect(
      errorFor('sarah@dekorenaar.be', ''),
      'Enter your email and password.',
    );
  });

  test('asks again for something that is no email', () {
    expect(errorFor('sarah', 'bakkerij123'), isNotNull);
    expect(errorFor('sarah@dekorenaar', 'bakkerij123'), isNotNull);
    expect(errorFor('sa rah@dekorenaar.be', 'bakkerij123'), isNotNull);
  });
}
