import 'package:dcw_core/dcw_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Initialises the backend client.
///
/// Lives here rather than in each app so that `supabase_flutter` is a
/// dependency of exactly one package. An app that imports the SDK directly is
/// an app that will eventually bypass a repository.
abstract final class DcwBackend {
  /// Brings up the Supabase client for [config] and returns it.
  ///
  /// [accessToken] supplies the caller's JWT on every request. This is the
  /// third-party auth hook: Postgres validates the token and resolves RLS from
  /// its `sub`. Firebase plugs into exactly this callback, so the wiring does
  /// not change when the real provider replaces the dev one.
  static Future<SupabaseClient> initialize(
    DcwConfig config, {
    Future<String?> Function()? accessToken,
  }) async {
    await Supabase.initialize(
      url: config.supabaseUrl,
      // The publishable key is public by design and defended by RLS. See D019.
      publishableKey: config.supabasePublishableKey,
      accessToken: accessToken,
    );
    return Supabase.instance.client;
  }
}
