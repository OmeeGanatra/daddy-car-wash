import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What we are allowed to send.
///
/// One switch, not a wall of them. Everything except offers is transactional —
/// the server refuses to turn those off — and listing them with a disabled
/// toggle beside each would imply a choice that does not exist.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _marketing = true;
  bool _saving = false;
  String? _error;

  Future<void> _setMarketing({required bool enabled}) async {
    final previous = _marketing;
    setState(() {
      _marketing = enabled;
      _saving = true;
      _error = null;
    });

    final result = await ref
        .read(notificationRepositoryProvider)
        .setMarketingEnabled(isEnabled: enabled);

    if (!mounted) return;
    result.fold(
      (_) => setState(() => _saving = false),
      // Put back, rather than leaving a switch showing a state the server
      // does not have. A toggle that lies is worse than one that refuses.
      (failure) => setState(() {
        _marketing = previous;
        _saving = false;
        _error = failure.code.startsWith('network')
            ? 'No connection. Your choice was not saved.'
            : 'Could not save that. Try again.';
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final registration = ref.watch(pushRegistrarProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(DcwSpacing.lg),
        children: [
          if (registration.permission == PushPermission.denied)
            Container(
              padding: const EdgeInsets.all(DcwSpacing.md),
              decoration: BoxDecoration(
                color: colors.onWarning,
                borderRadius: DcwRadius.allMd,
              ),
              child: Text(
                'Notifications are switched off for this app in your phone’s '
                'settings. Nothing below will reach you until you turn them '
                'back on there.',
                style: context.text.bodySmall.copyWith(color: colors.warning),
              ),
            ),
          if (registration.permission == PushPermission.denied)
            const SizedBox(height: DcwSpacing.lg),

          SwitchListTile(
            value: _marketing,
            onChanged: _saving
                ? null
                : (value) => _setMarketing(enabled: value),
            title: Text('Offers and news', style: context.text.bodyLarge),
            subtitle: Text(
              'Discounts and occasional updates. Never during the night.',
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            contentPadding: EdgeInsets.zero,
          ),

          if (_error != null) ...[
            const SizedBox(height: DcwSpacing.sm),
            Text(
              _error!,
              style: context.text.bodySmall.copyWith(color: colors.danger),
            ),
          ],

          const SizedBox(height: DcwSpacing.xl),
          const Divider(height: 1),
          const SizedBox(height: DcwSpacing.lg),

          Text('Always on', style: context.text.headingSmall),
          const SizedBox(height: DcwSpacing.xs),
          Text(
            'We will always tell you when your washer is on the way, when they '
            'arrive, when the wash is done, and about anything to do with your '
            'money. These are part of the service rather than marketing, so '
            'there is no switch for them.',
            style: context.text.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
