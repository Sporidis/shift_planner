/// Every path in the app, so a typo is a compile error instead of a 404.
abstract final class Routes {
  /// Not a page: the redirect sends everyone to their own start page.
  static const home = '/';

  static const login = '/login';
  static const schedule = '/schedule';
  static const employees = '/employees';
  static const locations = '/locations';
  static const myShifts = '/my-shifts';
}
