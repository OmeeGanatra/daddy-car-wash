import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:meta/meta.dart';

/// Whether the user has agreed to be notified.
enum PushPermission {
  /// Never asked. The only state in which asking is worth doing.
  notDetermined,
  granted,
  denied,

  /// Granted, but silently — iOS provisional authorisation. Notifications
  /// arrive in the notification centre without sound or banner until the user
  /// promotes them.
  provisional,
}

/// A push message as the app receives it.
@immutable
class PushMessage {
  const PushMessage({
    required this.data,
    this.title,
    this.body,
  });

  final Map<String, String> data;
  final String? title;
  final String? body;

  /// Where tapping it should take the user, as a route path.
  String? get deepLink => data['deep_link'];

  /// The notification row this came from, so an open can be recorded.
  String? get notificationId => data['notification_id'];

  String? get bookingId => data['booking_id'];
}

/// The device's side of push notifications.
///
/// An interface because the app must be runnable and testable before a
/// Firebase project exists, and because the two apps ask for permission at
/// different moments — the washer at sign-in, since they cannot work without
/// offers, and the customer only after their first booking, when the reason is
/// obvious and the answer is likely to be yes.
abstract interface class PushService {
  /// The current permission, without asking for it.
  Future<PushPermission> permission();

  /// Asks. Returns what the user chose.
  Future<PushPermission> requestPermission();

  /// The device token, and every replacement of it.
  ///
  /// A stream rather than a getter because FCM rotates tokens without warning
  /// — on reinstall, on restore from backup, occasionally for its own reasons.
  /// A token registered once at startup goes stale and the device silently
  /// stops receiving anything.
  Stream<String> tokens();

  /// Messages that arrived while the app was in front of the user.
  Stream<PushMessage> onMessage();

  /// Messages the user tapped, including the one that launched the app.
  Stream<PushMessage> onMessageOpened();
}

/// Does nothing, successfully.
///
/// Used in the dev flavour and in tests. Reports permission as denied rather
/// than granted so nothing downstream believes notifications are arriving when
/// they are not.
class NoopPushService implements PushService {
  final _tokens = StreamController<String>.broadcast();
  final _messages = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();

  PushPermission _permission = PushPermission.notDetermined;

  /// What [requestPermission] will answer. Set by tests.
  PushPermission grantOnRequest = PushPermission.granted;

  @override
  Future<PushPermission> permission() async => _permission;

  @override
  Future<PushPermission> requestPermission() async =>
      _permission = grantOnRequest;

  @override
  Stream<String> tokens() => _tokens.stream;

  @override
  Stream<PushMessage> onMessage() => _messages.stream;

  @override
  Stream<PushMessage> onMessageOpened() => _opened.stream;

  /// Pretends FCM issued a token.
  void emitToken(String token) => _tokens.add(token);

  /// Pretends a message arrived in the foreground.
  void emitMessage(PushMessage message) => _messages.add(message);

  /// Pretends the user tapped one.
  void emitOpened(PushMessage message) => _opened.add(message);

  Future<void> dispose() async {
    await _tokens.close();
    await _messages.close();
    await _opened.close();
  }
}

/// Registering this device, and the user's preferences.
abstract interface class NotificationRepository {
  /// Tells the server this device may be pushed to.
  Future<Result<void>> registerToken({
    required String token,
    required String platform,
    required String app,
    required String locale,
  });

  /// Records that the user opened one, so open rates are measured rather than
  /// guessed.
  Future<Result<void>> markOpened(String notificationId);

  /// Turns marketing on or off. Transactional categories are not offered,
  /// because the server refuses to turn them off.
  Future<Result<void>> setMarketingEnabled({required bool isEnabled});
}
