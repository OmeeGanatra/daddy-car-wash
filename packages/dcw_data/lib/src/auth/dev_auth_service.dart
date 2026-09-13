import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/auth/auth_service.dart';

/// An [AuthService] that mints a JWT the local Supabase stack will accept.
///
/// Exists so the whole app is exercisable against a seeded local database
/// before Firebase Auth has been initialised. Without a token the client is
/// `anon`, RLS hides everything, and every screen renders its empty state —
/// which tells you nothing about whether the screen works.
///
/// This is not a security hole in a shipped build: the token is signed with
/// the well-known *local development* secret, which no other environment uses,
/// so a token minted here is worthless anywhere else. The constructor refuses
/// to run outside the dev flavor regardless. See DECISIONS.md D043.
class LocalDevAuthService implements AuthService {
  LocalDevAuthService({
    required DcwFlavor flavor,
    required this.firebaseUid,
    required this.phone,
    this.jwtSecret = _localSupabaseSecret,
  }) {
    if (flavor != DcwFlavor.dev) {
      throw StateError(
        'LocalDevAuthService is dev-only. A non-dev build must use the real '
        'authentication provider.',
      );
    }
  }

  /// Supabase's documented local development secret. Identical on every
  /// developer machine, and used by no deployed environment.
  static const _localSupabaseSecret =
      'super-secret-jwt-token-with-at-least-32-characters-long';

  /// Which seeded profile to sign in as.
  final String firebaseUid;
  final String phone;
  final String jwtSecret;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> authStateChanges() => Stream<AuthUser?>.multi((controller) {
    controller.add(_current);
    final subscription = _controller.stream.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<Result<OtpChallenge>> sendOtp(String phoneE164) async =>
      Result.ok(OtpChallenge(token: 'local-dev', phone: phoneE164));

  /// Accepts any six-digit code. There is no SMS to check it against.
  @override
  Future<Result<AuthUser>> verifyOtp(
    OtpChallenge challenge,
    String code,
  ) async {
    if (code.length != 6) {
      return const Result.err(AuthFailure.invalidOtp());
    }
    _current = AuthUser(uid: firebaseUid, phone: phone);
    _controller.add(_current);
    return Result.ok(_current!);
  }

  @override
  Future<Result<String>> idToken({bool forceRefresh = false}) async {
    if (_current == null) {
      return const Result.err(AuthFailure.unauthenticated());
    }
    return Result.ok(_mint(_current!.uid));
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  void dispose() => _controller.close();

  /// Builds an HS256 token shaped like the Firebase one Postgres will later
  /// receive, so RLS resolves `auth.jwt() ->> 'sub'` exactly as in production.
  String _mint(String subject) {
    String encode(Map<String, dynamic> part) =>
        base64Url.encode(utf8.encode(jsonEncode(part))).replaceAll('=', '');

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    // dcw-lint-ignore: dcw_no_copy_in_shared_code — JWT header values named by
    // RFC 7515, not words anybody reads. Capitalised by the standard.
    final header = encode({'alg': 'HS256', 'typ': 'JWT'});
    final payload = encode({
      'sub': subject,
      'role': 'authenticated',
      'iat': now,
      'exp': now + 3600,
    });

    final signature = base64Url
        .encode(
          Hmac(
            sha256,
            utf8.encode(jwtSecret),
          ).convert(utf8.encode('$header.$payload')).bytes,
        )
        .replaceAll('=', '');

    return '$header.$payload.$signature';
  }
}
