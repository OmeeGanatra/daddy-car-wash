import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/providers/providers.dart';
import 'package:dcw_data/src/push/push_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps this device registered for push, for as long as someone is signed in.
///
/// Three things have to happen and all three are easy to forget separately:
/// the token has to reach the server, it has to be re-sent whenever FCM
/// rotates it, and it has to stop being this user's the moment they sign out.
/// Doing them in one place is the only way they stay in step.
class PushRegistrar extends Notifier<PushRegistrationState> {
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<PushMessage>? _openedSub;
  StreamSubscription<PushMessage>? _messageSub;

  /// Which app this is, as the server records it.
  ///
  /// Overridden per app rather than sniffed, because the two apps ship the
  /// same package and a token filed under the wrong one sends a customer their
  /// washer's notifications.
  static final Provider<String> appNameProvider = Provider<String>(
    (ref) => throw StateError('appNameProvider must be overridden'),
  );

  /// The language this device should be pushed in.
  ///
  /// Overridden by each app from its own locale controller, and re-read on
  /// every registration — so changing the language in the app changes the
  /// language of the next notification without anything else happening.
  static final Provider<String> localeProvider = Provider<String>(
    (ref) => 'en',
  );

  @override
  PushRegistrationState build() {
    ref.onDispose(() {
      unawaited(_tokenSub?.cancel());
      unawaited(_openedSub?.cancel());
      unawaited(_messageSub?.cancel());
    });

    // Watched, not read: signing out has to tear this down, and signing in as
    // someone else has to register the same token against the new user.
    final session = ref.watch(authStateProvider).value;
    if (session == null) {
      unawaited(_tokenSub?.cancel());
      _tokenSub = null;
      return const PushRegistrationState();
    }

    unawaited(_start());
    return const PushRegistrationState();
  }

  Future<void> _start() async {
    final push = ref.read(pushServiceProvider);

    final existing = await push.permission();
    state = state.copyWith(permission: existing);

    await _tokenSub?.cancel();
    _tokenSub = push.tokens().listen((token) => unawaited(_register(token)));

    _openedSub ??= push.onMessageOpened().listen((message) {
      final id = message.notificationId;
      if (id != null) {
        unawaited(ref.read(notificationRepositoryProvider).markOpened(id));
      }
      state = state.copyWith(pendingLink: message.deepLink);
    });

    _messageSub ??= push.onMessage().listen(_refresh);
  }

  /// Re-reads whatever a foreground notification was about.
  ///
  /// iOS does not display a notification that arrives while the app is in
  /// front of the user, so without this a customer watching their own booking
  /// sees nothing happen when their washer sets out. Both apps get the same
  /// treatment: the families below are keyed by booking id, and invalidating
  /// one nothing is watching costs nothing.
  ///
  /// The tracking screen has its own live feed and does not need this. The
  /// lists and the detail screens have no feed at all, and this is the only
  /// thing that moves them.
  void _refresh(PushMessage message) {
    final bookingId = message.bookingId;
    if (bookingId == null) return;
    ref
      ..invalidate(bookingByIdProvider(bookingId))
      ..invalidate(myBookingsProvider)
      ..invalidate(washerJobProvider(bookingId))
      ..invalidate(myJobsProvider);
  }

  /// Asks for permission, and registers if it is given.
  ///
  /// Called at the moment the reason is obvious — the washer at sign-in,
  /// because they cannot be offered work without it; the customer after their
  /// first booking, when "we will tell you when your washer is on the way" is
  /// a sentence they have just earned. Asking on first launch is how an app
  /// gets a permanent no.
  Future<PushPermission> ask() async {
    final push = ref.read(pushServiceProvider);
    final result = await push.requestPermission();
    state = state.copyWith(permission: result);
    return result;
  }

  Future<void> _register(String token) async {
    final result = await ref
        .read(notificationRepositoryProvider)
        .registerToken(
          token: token,
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
          app: ref.read(appNameProvider),
          locale: ref.read(PushRegistrar.localeProvider),
        );
    state = result.fold(
      (_) => state.copyWith(token: token, clearFailure: true),
      (failure) => state.copyWith(failure: failure),
    );
  }

  /// Consumes the deep link a tapped notification asked for.
  ///
  /// Read-and-clear, because a link that stays in state is a link the router
  /// navigates to again on the next rebuild.
  String? takePendingLink() {
    final link = state.pendingLink;
    if (link != null) state = state.copyWith(clearLink: true);
    return link;
  }
}

@immutable
class PushRegistrationState {
  const PushRegistrationState({
    this.permission = PushPermission.notDetermined,
    this.token,
    this.pendingLink,
    this.failure,
  });

  final PushPermission permission;
  final String? token;

  /// Where a tapped notification wants to go, until something takes it.
  final String? pendingLink;
  final DcwFailure? failure;

  bool get isRegistered => token != null && failure == null;

  bool get mayAsk => permission == PushPermission.notDetermined;

  PushRegistrationState copyWith({
    PushPermission? permission,
    String? token,
    String? pendingLink,
    DcwFailure? failure,
    bool clearLink = false,
    bool clearFailure = false,
  }) => PushRegistrationState(
    permission: permission ?? this.permission,
    token: token ?? this.token,
    pendingLink: clearLink ? null : (pendingLink ?? this.pendingLink),
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}
