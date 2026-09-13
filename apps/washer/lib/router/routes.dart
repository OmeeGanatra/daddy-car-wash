/// Every route path in the washer app.
abstract final class Routes {
  static const splash = '/splash';
  static const phone = '/auth/phone';
  static const otp = '/auth/otp';
  static const profile = '/auth/profile';

  /// Shown to a washer who has signed in but is not cleared to work.
  static const status = '/status';

  static const jobs = '/';

  /// One job's live flow, `$job/:id`. A child of the jobs tab, so the bar
  /// stays put while a washer works.
  static const job = '/job';

  static const earnings = '/earnings';
  static const account = '/account';
  static const language = '/settings/language';

  static const Set<String> publicRoutes = {phone, otp};
}
