/// Which environment a build points at.
///
/// Selected at compile time with `--dart-define=DCW_FLAVOR=…`, never at
/// runtime, so a production build has no code path that can reach a staging
/// database.
enum DcwFlavor {
  dev('dev', 'DCW Dev'),
  staging('staging', 'DCW Staging'),
  prod('prod', 'WASHIT');

  const DcwFlavor(this.key, this.displayName);

  final String key;

  /// Shown in the app title and launcher, so nobody demos staging by accident.
  final String displayName;

  /// Resolved from the compile-time environment.
  ///
  /// Defaults to [dev]: the failure mode of an unset flavor should be a
  /// harmless local build, never an accidental production one.
  static DcwFlavor get current {
    const key = String.fromEnvironment('DCW_FLAVOR', defaultValue: 'dev');
    for (final flavor in DcwFlavor.values) {
      if (flavor.key == key) return flavor;
    }
    throw StateError(
      'Unknown DCW_FLAVOR "$key". Expected one of: '
      '${DcwFlavor.values.map((f) => f.key).join(', ')}.',
    );
  }

  /// Non-production builds carry a visible banner, because the single most
  /// expensive support ticket is one raised against the wrong environment.
  bool get showsEnvironmentBanner => this != DcwFlavor.prod;
}

/// Environment-specific endpoints and keys.
///
/// Everything here is public by design — the Supabase publishable key and the
/// Maps key ship in the bundle and are defended by RLS and by bundle-ID
/// restriction respectively. Nothing secret is ever passed through
/// --dart-define; see DECISIONS.md D019.
class DcwConfig {
  const DcwConfig({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.firebaseProjectId,
    required this.mapboxPublicToken,
    required this.firebaseIosApiKey,
    required this.firebaseAndroidApiKey,
    required this.firebaseWebApiKey,
  });

  /// Reads the compile-time environment.
  factory DcwConfig.fromEnvironment() => DcwConfig(
    flavor: DcwFlavor.current,
    supabaseUrl: const String.fromEnvironment('DCW_SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'DCW_SUPABASE_PUBLISHABLE_KEY',
    ),
    firebaseProjectId: const String.fromEnvironment('DCW_FIREBASE_PROJECT_ID'),
    mapboxPublicToken: const String.fromEnvironment('DCW_MAPBOX_PUBLIC_TOKEN'),
    firebaseIosApiKey: const String.fromEnvironment('DCW_FIREBASE_IOS_API_KEY'),
    firebaseAndroidApiKey: const String.fromEnvironment(
      'DCW_FIREBASE_ANDROID_API_KEY',
    ),
    firebaseWebApiKey: const String.fromEnvironment('DCW_FIREBASE_WEB_API_KEY'),
  );

  final DcwFlavor flavor;
  final String supabaseUrl;
  final String supabasePublishableKey;
  final String firebaseProjectId;

  /// The Firebase API key the iPhone apps use, `AIza…`.
  ///
  /// Public in the same way as the Supabase publishable key: it names the
  /// project rather than unlocking it, and every Firebase app carries its own.
  /// What stands between it and the data is the API gateway, which accepts
  /// only tokens Google signed for this project, and row-level security behind
  /// that. Unused by dev builds, which sign in against the local stack.
  final String firebaseIosApiKey;

  /// The Firebase API key the Android apps use: a key of its own, which
  /// Google restricts to the two Android apps and the certificates that sign
  /// them. Public in the same way as the iPhone one.
  final String firebaseAndroidApiKey;

  /// The browser key, for the customer app's web build only (D161). Phone
  /// builds do without it, so it is not part of [isComplete]; a web build
  /// without it says so on its first screen.
  final String firebaseWebApiKey;

  /// A copy with no map, for the web build: the Mapbox plugin has no web
  /// implementation, and every screen already works without a map (D106).
  DcwConfig withoutMaps() => DcwConfig(
    flavor: flavor,
    supabaseUrl: supabaseUrl,
    supabasePublishableKey: supabasePublishableKey,
    firebaseProjectId: firebaseProjectId,
    mapboxPublicToken: '',
    firebaseIosApiKey: firebaseIosApiKey,
    firebaseAndroidApiKey: firebaseAndroidApiKey,
    firebaseWebApiKey: firebaseWebApiKey,
  );

  /// Whether this build signs in through Firebase rather than as a seeded
  /// local profile.
  bool get usesFirebase => flavor != DcwFlavor.dev;

  /// Mapbox public access token, `pk.…`.
  ///
  /// Ships in the bundle by design, like the Supabase publishable key: it is
  /// scoped to public styles and tiles, and Mapbox defends it with URL and
  /// bundle-ID restrictions rather than with secrecy. The *secret* download
  /// token, `sk.…`, is a build-machine credential and never appears here or
  /// anywhere else in this repository.
  ///
  /// Empty is a supported state. Tracking falls back to distance and an ETA,
  /// which is what a customer actually asks, and says nothing about a map.
  final String mapboxPublicToken;

  bool get hasMaps => mapboxPublicToken.isNotEmpty;

  /// Whether the build has everything it needs to talk to a backend.
  ///
  /// Checked at startup so a misconfigured build fails immediately and
  /// loudly, rather than at the first network call in front of a customer.
  bool get isComplete =>
      supabaseUrl.isNotEmpty &&
      supabasePublishableKey.isNotEmpty &&
      firebaseProjectId.isNotEmpty &&
      (!usesFirebase ||
          (firebaseIosApiKey.isNotEmpty && firebaseAndroidApiKey.isNotEmpty));

  /// Deliberately not part of [isComplete]: an app with no map token is a
  /// working app with a simpler tracking screen, not a broken one.
  List<String> get missingKeys => [
    if (supabaseUrl.isEmpty) 'DCW_SUPABASE_URL',
    if (supabasePublishableKey.isEmpty) 'DCW_SUPABASE_PUBLISHABLE_KEY',
    if (firebaseProjectId.isEmpty) 'DCW_FIREBASE_PROJECT_ID',
    if (usesFirebase && firebaseIosApiKey.isEmpty) 'DCW_FIREBASE_IOS_API_KEY',
    if (usesFirebase && firebaseAndroidApiKey.isEmpty)
      'DCW_FIREBASE_ANDROID_API_KEY',
  ];
}
