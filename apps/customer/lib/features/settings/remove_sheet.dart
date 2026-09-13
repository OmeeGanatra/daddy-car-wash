import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';

/// Asks before removing an address or a car, and says why when the server
/// refuses.
///
/// Both lists could be added to and never pruned, so they filled up with sold
/// cars and old flats that the booking funnel then made you scroll past.
///
/// Removal is soft on the server: the row survives so that bookings which used
/// it still resolve, which is what the copy means by "washes you have already
/// had keep it". A booking still running refuses the removal outright — the
/// only refusal in this app a customer can clear themselves.
class RemoveSheet extends StatefulWidget {
  const RemoveSheet({
    required this.title,
    required this.body,
    required this.remove,
    super.key,
  });

  final String title;
  final String body;
  final Future<Result<void>> Function() remove;

  /// Resolves true when something was actually removed.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String body,
    required Future<Result<void>> Function() remove,
  }) async =>
      await showModalBottomSheet<bool>(
        context: context,
        // Sized to its content: a refusal adds a line, and at a large text
        // scale the sheet is taller than the default half-screen allows.
        isScrollControlled: true,
        builder: (context) =>
            RemoveSheet(title: title, body: body, remove: remove),
      ) ??
      false;

  @override
  State<RemoveSheet> createState() => _RemoveSheetState();
}

class _RemoveSheetState extends State<RemoveSheet> {
  bool _removing = false;
  String? _error;

  Future<void> _confirm() async {
    final s = AppStrings.of(context);
    setState(() {
      _removing = true;
      _error = null;
    });

    final result = await widget.remove();
    if (!mounted) return;

    result.fold(
      (_) => Navigator.of(context).pop(true),
      (failure) => setState(() {
        _removing = false;
        _error = switch (failure) {
          ConflictFailure(code: 'conflict.in_use') => s.errorInUse,
          final f when f.code.startsWith('network') => s.commonOffline,
          _ => s.removeFailed,
        };
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DcwSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: context.text.headingMedium),
            const SizedBox(height: DcwSpacing.sm),
            Text(
              widget.body,
              style: context.text.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: DcwSpacing.md),
              Text(
                _error!,
                style: context.text.bodyMedium.copyWith(color: colors.danger),
              ),
            ],
            const SizedBox(height: DcwSpacing.xxl),
            DcwButton(
              label: s.commonRemove,
              variant: DcwButtonVariant.destructive,
              onPressed: _confirm,
              isLoading: _removing,
              isFullWidth: true,
            ),
            const SizedBox(height: DcwSpacing.sm),
            DcwButton(
              label: s.commonKeep,
              variant: DcwButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(false),
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}
