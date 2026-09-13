import 'dart:async';
import 'dart:io';

import 'package:dcw_core/dcw_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Runs [body], converting anything it throws into a [DcwFailure].
///
/// Every repository call goes through here so that failure handling is defined
/// once. Without it, each call site invents its own mapping and RLS denials
/// end up rendered as "something went wrong".
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Result.ok(await body());
  } on PostgrestException catch (error) {
    return Result.err(_fromPostgrest(error));
  } on FunctionException catch (error) {
    return Result.err(_fromFunction(error));
  } on AuthException catch (_) {
    return const Result.err(AuthFailure.unauthenticated());
  } on SocketException catch (_) {
    return const Result.err(NetworkFailure.offline());
  } on TimeoutException catch (_) {
    return const Result.err(NetworkFailure.timeout());
  }
  // ArgumentError is an Error rather than an Exception, so catching it is
  // normally wrong. It is caught here on purpose: the enum parsers throw it
  // when the database holds a value this client does not know, and crashing a
  // customer's app over schema drift is worse than reporting it.
  // ignore: avoid_catching_errors
  on ArgumentError catch (error) {
    return Result.err(UnexpectedFailure(error));
  }
  // The catch-all is the point of this function: anything not anticipated
  // above must still become a Result rather than escaping as an unhandled
  // async error somewhere the user cannot be told about it.
  // ignore: avoid_catches_without_on_clauses
  catch (error, stack) {
    return Result.err(UnexpectedFailure(error, stack));
  }
}

/// Turns an Edge Function's error body into the same failures a query yields.
///
/// Every function answers with `{error: {code, message}}` and a status, and
/// until now all of that arrived as UnexpectedFailure — so a booking that was
/// already paid and a signature that did not verify were the same shrug to the
/// customer. The code is what is switched on; the message is for logs.
DcwFailure _fromFunction(FunctionException error) {
  // status 0 means the request never left the phone.
  if (error.status == 0) return const NetworkFailure.offline();

  final details = error.details;
  final body = details is Map<String, dynamic> ? details['error'] : null;
  final code = body is Map<String, dynamic> ? body['code'] as String? : null;

  switch (code) {
    case 'unauthenticated':
      return const AuthFailure.unauthenticated();
    case 'not_found':
      return const NotFoundFailure('record');
    case 'not_payable':
      return const ConflictFailure.illegalTransition();
    case 'invalid_signature':
      return const PaymentFailure.verificationFailed();
    case 'provider_error':
    case 'record_failed':
      return const PaymentFailure.declined();
    case 'invalid_request':
      return const ValidationFailure(
        field: 'request',
        messageKey: 'errorUnexpected',
      );
  }

  // Rate limiting is answered by every function the same way and carries no
  // body worth parsing.
  if (error.status == 429) {
    return const AuthFailure.rateLimited(Duration(seconds: 30));
  }
  if (error.status >= 500) return NetworkFailure.server(error.status);
  return UnexpectedFailure('Edge function ${error.status}: $code');
}

DcwFailure _fromPostgrest(PostgrestException error) {
  switch (error.code) {
    // Row Level Security refused the operation. Deliberately reported as
    // not-found rather than forbidden: telling someone a booking exists but
    // is not theirs leaks more than it helps.
    case '42501':
    case 'PGRST301':
      return const NotFoundFailure('record');
    case 'PGRST116':
      return const NotFoundFailure('record');
    case '23505':
      return const ConflictFailure.slotFull();
    case '23P01':
      // The washer double-booking exclusion constraint.
      return const ConflictFailure.washerUnavailable();
    case '23514':
      // A CHECK failed — an illegal status transition, or a price that does
      // not reconcile.
      return const ConflictFailure.illegalTransition();
    case '23503':
      return const NotFoundFailure('related record');
    // object_in_use, raised when something still running references the row —
    // an address a washer is on the way to, or the car being washed.
    case '55006':
      return const ConflictFailure.inUse();
    // PL/pgSQL's no_data_found. Raised by create_booking when a slot is taken
    // and by every washer RPC for a job that is not the caller's — both of
    // which were reaching the user as "something went wrong" before this.
    case 'P0002':
    case '02000':
      return const NotFoundFailure('record');
    // The washer submitted the wrong job code. Distinct from every other
    // refusal because it is the one the washer can fix by asking again.
    case '28P01':
      return const ValidationFailure(
        field: 'code',
        messageKey: 'errorWrongJobCode',
      );
    default:
      return UnexpectedFailure(
        'Postgrest ${error.code}: ${error.message}',
      );
  }
}
