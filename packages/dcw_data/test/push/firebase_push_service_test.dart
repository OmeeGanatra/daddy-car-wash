import 'package:dcw_data/dcw_data.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('permission, in our words', () {
    final cases = {
      AuthorizationStatus.authorized: PushPermission.granted,
      AuthorizationStatus.provisional: PushPermission.provisional,
      AuthorizationStatus.denied: PushPermission.denied,
      AuthorizationStatus.deniedPermanently: PushPermission.denied,
      AuthorizationStatus.notDetermined: PushPermission.notDetermined,
    };
    for (final MapEntry(key: fcm, value: ours) in cases.entries) {
      test('$fcm is $ours', () => expect(permissionFrom(fcm), ours));
    }
  });

  group('a message as the app handles it', () {
    test('carries what the sender put in it', () {
      final message = pushMessageFrom(
        const RemoteMessage(
          data: {
            'notification_id': 'n-1',
            'template_key': 'washer_en_route',
            'deep_link': '/bookings/b-1/track',
            'booking_id': 'b-1',
          },
          notification: RemoteNotification(
            title: 'Ravi is on the way',
            body: 'About 12 minutes away.',
          ),
        ),
      );
      expect(message.notificationId, 'n-1');
      expect(message.deepLink, '/bookings/b-1/track');
      expect(message.bookingId, 'b-1');
      expect(message.title, 'Ravi is on the way');
    });

    test('a value FCM hands over untyped still arrives, as text', () {
      // The sender writes only strings, but FCM types data as dynamic; a
      // number must not cost the app its deep link.
      final message = pushMessageFrom(
        const RemoteMessage(data: {'booking_id': 42, 'deep_link': '/x'}),
      );
      expect(message.bookingId, '42');
      expect(message.deepLink, '/x');
    });

    test('a data-only message has no title and no body, and is fine', () {
      final message = pushMessageFrom(
        const RemoteMessage(data: {'booking_id': 'b-1'}),
      );
      expect(message.title, isNull);
      expect(message.body, isNull);
      expect(message.bookingId, 'b-1');
    });
  });
}
