import 'package:dcw_core/src/result/failure.dart';
import 'package:meta/meta.dart';

/// The outcome of an operation that can fail in a way the caller must handle.
///
/// Exceptions are reserved for programmer error — an illegal state transition,
/// a null that should not be null. Anything a user can cause (no network, a
/// full slot, a declined card) comes back as a [Result] so the compiler
/// forces the caller to deal with it.
@immutable
sealed class Result<T> {
  const Result();

  /// A successful outcome.
  const factory Result.ok(T value) = Ok<T>;

  /// A failed outcome.
  const factory Result.err(DcwFailure failure) = Err<T>;

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  /// The value, or null if this failed.
  T? get valueOrNull => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>() => null,
  };

  /// The failure, or null if this succeeded.
  DcwFailure? get failureOrNull => switch (this) {
    Ok<T>() => null,
    Err<T>(:final failure) => failure,
  };

  /// Collapses both branches into a single value.
  R fold<R>(
    R Function(T value) onOk,
    R Function(DcwFailure failure) onErr,
  ) => switch (this) {
    Ok<T>(:final value) => onOk(value),
    Err<T>(:final failure) => onErr(failure),
  };

  /// Transforms a success, leaving a failure untouched.
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
    Ok<T>(:final value) => Ok<R>(transform(value)),
    Err<T>(:final failure) => Err<R>(failure),
  };

  /// Chains another fallible operation onto a success.
  Result<R> flatMap<R>(Result<R> Function(T value) transform) => switch (this) {
    Ok<T>(:final value) => transform(value),
    Err<T>(:final failure) => Err<R>(failure),
  };

  /// Transforms a failure, leaving a success untouched.
  Result<T> mapErr(DcwFailure Function(DcwFailure failure) transform) =>
      switch (this) {
        Ok<T>() => this,
        Err<T>(:final failure) => Err<T>(transform(failure)),
      };

  /// The value, or [fallback] if this failed.
  T getOrElse(T Function(DcwFailure failure) fallback) => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>(:final failure) => fallback(failure),
  };
}

/// A successful [Result].
final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Ok<T> && other.value == value);

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Ok($value)';
}

/// A failed [Result].
final class Err<T> extends Result<T> {
  const Err(this.failure);

  final DcwFailure failure;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Err<T> && other.failure == failure);

  @override
  int get hashCode => failure.hashCode;

  @override
  String toString() => 'Err($failure)';
}
