/// Domain primitives shared by every WASHIT surface.
///
/// This package is pure Dart with no Flutter, no network and no I/O. Anything
/// that needs a plugin, a socket or a file belongs in `dcw_data` instead.
library;

export 'src/auth/otp_rate_limiter.dart';
export 'src/booking/booking_code_phase.dart';
export 'src/booking/booking_status.dart';
export 'src/booking/cancellation_policy.dart';
export 'src/config/flavor.dart';
export 'src/config/links.dart';
export 'src/enums/domain_enums.dart';
export 'src/money/basis_points.dart';
export 'src/money/paise.dart';
export 'src/result/failure.dart';
export 'src/result/result.dart';
export 'src/time/ist.dart';
export 'src/validation/validators.dart';
