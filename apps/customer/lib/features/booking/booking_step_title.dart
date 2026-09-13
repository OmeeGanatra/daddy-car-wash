import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/src/l10n/app_strings.dart';

/// The question each step of the funnel asks.
///
/// A function taking the catalogue rather than a getter on [BookingStep],
/// which is what it was: the five titles were English literals on the enum
/// while `app_hi.arb` held all five translations, so the Hindi funnel asked
/// every question in English. See DECISIONS.md D135.
String bookingStepTitle(AppStrings s, BookingStep step) => switch (step) {
  BookingStep.vehicle => s.bookStepVehicle,
  BookingStep.service => s.bookStepService,
  BookingStep.address => s.bookStepAddress,
  BookingStep.slot => s.bookStepSlot,
  BookingStep.review => s.bookStepReview,
};
