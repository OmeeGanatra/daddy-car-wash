import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/auth/auth_service.dart';
import 'package:dcw_data/src/auth/firebase_auth_service.dart';
import 'package:dcw_data/src/push/firebase_push_service.dart';
import 'package:dcw_data/src/push/push_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Each app's registration in the DCWash Firebase project.
///
/// Identifiers, not credentials: they say which app is asking, and Firebase
/// checks them against the bundle id, or on Android the package name and
/// signing certificate, the request comes from. The one value
/// that looks like a key, the API key, arrives through the environment like
/// every other public key the apps carry (D019), which also keeps it out of git
/// where a secret scanner would flag it.
enum DcwFirebaseApp {
  customer(
    iosAppId: '1:297852058971:ios:e0a02c8d1060d8c7c0ae7e',
    androidAppId: '1:297852058971:android:3e7d565565a93518c0ae7e',
    iosBundleId: 'com.daddycarwash.customer',
    webAppId: '1:297852058971:web:0f7305e02be59c61c0ae7e',
  ),
  washer(
    iosAppId: '1:297852058971:ios:a00791e605c612cfc0ae7e',
    androidAppId: '1:297852058971:android:8da556a601644b9fc0ae7e',
    iosBundleId: 'com.daddycarwash.washer',
  );

  const DcwFirebaseApp({
    required this.iosAppId,
    required this.androidAppId,
    required this.iosBundleId,
    this.webAppId,
  });

  final String iosAppId;

  /// Registered under the same name on Android, the production package
  /// `--flavor prod` builds; the dev and staging packages are not registered.
  final String androidAppId;
  final String iosBundleId;

  /// The customer app's web build at washit.me/book (D161). The washer app has
  /// no web build.
  final String? webAppId;

  /// The project both registrations belong to.
  static const projectId = 'dcwash-4013f';
  static const messagingSenderId = '297852058971';
  static const storageBucket = 'dcwash-4013f.firebasestorage.app';
}

/// Brings Firebase up for one app.
///
/// Here rather than in the apps for the reason `DcwBackend` is: the Firebase
/// SDK is a dependency of this package alone, so no screen can reach past a
/// repository to it.
abstract final class DcwFirebase {
  /// Initialises Firebase for [app] and returns its sign-in and push.
  ///
  /// Throws [SignInUnavailable] naming the problem when the build cannot sign
  /// in, so the app can say so on its first screen instead of failing on the
  /// first code a user asks for.
  static Future<DcwFirebaseServices> start(
    DcwConfig config,
    DcwFirebaseApp app,
  ) async {
    if (config.firebaseProjectId != DcwFirebaseApp.projectId) {
      throw SignInUnavailable(
        'DCW_FIREBASE_PROJECT_ID is "${config.firebaseProjectId}", but the '
        'apps are registered in ${DcwFirebaseApp.projectId}.',
      );
    }
    if (kIsWeb) return _startOnWeb(config, app);
    final android = defaultTargetPlatform == TargetPlatform.android;
    if (!android && defaultTargetPlatform != TargetPlatform.iOS) {
      throw const SignInUnavailable(
        'The apps are registered in Firebase for iPhone and Android only.',
      );
    }
    final FirebaseApp firebase;
    try {
      firebase = await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: android
              ? config.firebaseAndroidApiKey
              : config.firebaseIosApiKey,
          appId: android ? app.androidAppId : app.iosAppId,
          messagingSenderId: DcwFirebaseApp.messagingSenderId,
          projectId: DcwFirebaseApp.projectId,
          storageBucket: DcwFirebaseApp.storageBucket,
          iosBundleId: app.iosBundleId,
        ),
      );
    } on FirebaseException catch (error) {
      throw SignInUnavailable('Firebase would not start: ${error.message}');
    }
    return DcwFirebaseServices(
      auth: FirebaseAuthService(FirebaseAuth.instanceFor(app: firebase)),
      push: FirebasePushService(FirebaseMessaging.instance),
    );
  }
}

/// The browser: sign-in only. Push in a browser needs a service worker and a
/// VAPID key for a feature the web build does not need tonight, so it has none
/// and the app runs as it does when push is declined (D161).
Future<DcwFirebaseServices> _startOnWeb(
  DcwConfig config,
  DcwFirebaseApp app,
) async {
  final appId = app.webAppId;
  if (appId == null || config.firebaseWebApiKey.isEmpty) {
    throw const SignInUnavailable(
      'This app has no web build configured: DCW_FIREBASE_WEB_API_KEY.',
    );
  }
  final FirebaseApp firebase;
  try {
    firebase = await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: config.firebaseWebApiKey,
        appId: appId,
        messagingSenderId: DcwFirebaseApp.messagingSenderId,
        projectId: DcwFirebaseApp.projectId,
        storageBucket: DcwFirebaseApp.storageBucket,
        authDomain: '${DcwFirebaseApp.projectId}.firebaseapp.com',
      ),
    );
  } on FirebaseException catch (error) {
    throw SignInUnavailable('Firebase would not start: ${error.message}');
  }
  return DcwFirebaseServices(
    auth: FirebaseAuthService(FirebaseAuth.instanceFor(app: firebase)),
  );
}

/// What Firebase gives a build: phone sign-in and push.
class DcwFirebaseServices {
  const DcwFirebaseServices({required this.auth, this.push});

  final AuthService auth;

  /// None on the web (D161).
  final PushService? push;
}

/// This build cannot sign anyone in, and [message] says why.
///
/// A configuration problem rather than a user's: the wrong project, a platform
/// not yet registered, a key Firebase refuses. Shown on the app's first screen.
class SignInUnavailable implements Exception {
  const SignInUnavailable(this.message);

  final String message;

  @override
  String toString() => 'SignInUnavailable: $message';
}
