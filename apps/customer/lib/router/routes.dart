/// Every route path in the customer app, in one place.
///
/// Strings rather than an enum so they read naturally in a redirect, but
/// centralised so a typo in one screen cannot silently route nowhere.
abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const phone = '/auth/phone';
  static const otp = '/auth/otp';
  static const profile = '/auth/profile';
  static const home = '/';
  static const account = '/account';
  static const vehicles = '/vehicles';
  static const addVehicle = '/vehicles/add';
  static const book = '/book';
  static const bookings = '/bookings';
  static const addresses = '/addresses';
  static const addAddress = '/addresses/add';
  static const notificationSettings = '/settings/notifications';
  static const support = '/help';
  static const language = '/settings/language';

  /// `$bookings/:id/invoice`.
  static const invoiceSuffix = 'invoice';

  /// Routes reachable without being signed in.
  static const Set<String> publicRoutes = {onboarding, phone, otp};
}
