import 'dart:async';

import 'package:dcw_data/src/push/push_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Push through Firebase Cloud Messaging, which D001 chose.
///
/// The server end is the API's /internal/push, which Cloud Scheduler knocks
/// every minute; it sends what Postgres queued to every token this registers
/// (D151). Nothing here decides when to ask for permission — `PushRegistrar`
/// does, at the moment the reason is obvious.
class FirebasePushService implements PushService {
  FirebasePushService(
    this._messaging, {
    Stream<RemoteMessage>? foreground,
    Stream<RemoteMessage>? opened,
    this._apnsWait = const Duration(seconds: 10),
  }) : _foreground = foreground ?? FirebaseMessaging.onMessage,
       _opened = opened ?? FirebaseMessaging.onMessageOpenedApp;

  final FirebaseMessaging _messaging;
  final Stream<RemoteMessage> _foreground;
  final Stream<RemoteMessage> _opened;
  final Duration _apnsWait;

  @override
  Future<PushPermission> permission() async => permissionFrom(
    (await _messaging.getNotificationSettings()).authorizationStatus,
  );

  @override
  Future<PushPermission> requestPermission() async => permissionFrom(
    (await _messaging.requestPermission()).authorizationStatus,
  );

  /// The current token, then every one that replaces it.
  ///
  /// On an iPhone FCM cannot issue a token until Apple has issued the device's
  /// APNs token, which lands a moment after launch; asking before then throws.
  /// So this waits for it, briefly, and emits nothing rather than failing if
  /// it never comes — a simulator, or a build without the push entitlement.
  @override
  Stream<String> tokens() => Stream<String>.multi((controller) {
    final refresh = _messaging.onTokenRefresh.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = refresh.cancel;
    unawaited(
      _currentToken().then((token) {
        if (token != null && !controller.isClosed) controller.add(token);
      }),
    );
  });

  Future<String?> _currentToken() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final deadline = DateTime.now().add(_apnsWait);
      while (await _messaging.getAPNSToken() == null) {
        if (DateTime.now().isAfter(deadline)) return null;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    try {
      return await _messaging.getToken();
    } on FirebaseException {
      return null;
    }
  }

  @override
  Stream<PushMessage> onMessage() => _foreground.map(pushMessageFrom);

  /// Taps, including the one that launched the app from a cold start, which
  /// FCM reports separately and only once.
  @override
  Stream<PushMessage> onMessageOpened() => Stream<PushMessage>.multi((
    controller,
  ) {
    final taps = _opened
        .map(pushMessageFrom)
        .listen(controller.add, onError: controller.addError);
    controller.onCancel = taps.cancel;
    unawaited(
      _messaging.getInitialMessage().then((launch) {
        if (launch != null && !controller.isClosed) {
          controller.add(pushMessageFrom(launch));
        }
      }),
    );
  });
}

/// FCM's permission states in ours.
@visibleForTesting
PushPermission permissionFrom(AuthorizationStatus status) => switch (status) {
  AuthorizationStatus.authorized => PushPermission.granted,
  AuthorizationStatus.provisional => PushPermission.provisional,
  // Android's "don't ask again" is a no we cannot ask past, which is what
  // denied means to everything above this.
  AuthorizationStatus.denied ||
  AuthorizationStatus.deniedPermanently => PushPermission.denied,
  AuthorizationStatus.notDetermined => PushPermission.notDetermined,
};

/// A received message as the app handles it.
///
/// FCM's data values arrive typed as dynamic although the sender only ever
/// writes strings; anything else is stringified rather than dropped, so a
/// deep link is never lost to a type check.
@visibleForTesting
PushMessage pushMessageFrom(RemoteMessage message) => PushMessage(
  data: {
    for (final entry in message.data.entries)
      if (entry.value != null) entry.key: entry.value.toString(),
  },
  title: message.notification?.title,
  body: message.notification?.body,
);
