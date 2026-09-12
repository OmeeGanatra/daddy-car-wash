import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/push/push_service.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  const SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<void>> registerToken({
    required String token,
    required String platform,
    required String app,
  }) => guard(() async {
    await _client.rpc<void>(
      'register_device_token',
      params: {
        'p_token': token,
        'p_platform': platform,
        'p_app': app,
      },
    );
  });

  @override
  Future<Result<void>> markOpened(String notificationId) => guard(() async {
    await _client.rpc<void>(
      'mark_notification_opened',
      params: {
        'p_id': notificationId,
      },
    );
  });

  @override
  Future<Result<void>> setMarketingEnabled({required bool isEnabled}) =>
      guard(() async {
        await _client.rpc<void>(
          'set_notification_preference',
          params: {
            'p_category': 'marketing',
            'p_is_enabled': isEnabled,
          },
        );
      });
}

/// Records calls instead of making them.
class FakeNotificationRepository implements NotificationRepository {
  final List<String> registeredTokens = [];
  final List<String> opened = [];
  bool? marketingEnabled;

  DcwFailure? nextFailure;

  DcwFailure? _take() {
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<void>> registerToken({
    required String token,
    required String platform,
    required String app,
  }) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    registeredTokens.add(token);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> markOpened(String notificationId) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    opened.add(notificationId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> setMarketingEnabled({required bool isEnabled}) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    marketingEnabled = isEnabled;
    return const Result.ok(null);
  }
}
