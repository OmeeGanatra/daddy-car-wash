import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Rate a finished wash.
///
/// One chance, said plainly before the customer taps. A rating that can be
/// changed after the washer has seen it is a lever, and nobody is served by
/// pretending otherwise after the fact.
class RateSheet extends ConsumerStatefulWidget {
  const RateSheet({required this.booking, super.key});

  final Booking booking;

  static Future<bool?> show(BuildContext context, Booking booking) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (context) => RateSheet(booking: booking),
      );

  @override
  ConsumerState<RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends ConsumerState<RateSheet> {
  int _stars = 0;
  final _comment = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await ref
        .read(bookingRepositoryProvider)
        .rate(
          widget.booking.id,
          _stars,
          comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
        );

    if (!mounted) return;
    result.fold(
      (_) {
        ref
          ..invalidate(myBookingsProvider)
          ..invalidate(bookingByIdProvider(widget.booking.id));
        Navigator.of(context).pop(true);
      },
      (failure) => setState(() {
        _submitting = false;
        _error = switch (failure) {
          final ConflictFailure _ => 'This wash has already been rated.',
          final DcwFailure f when f.code.startsWith('network') =>
            'No connection. Try again in a moment.',
          _ => 'Could not save that. Try again.',
        };
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.only(
        left: DcwSpacing.lg,
        right: DcwSpacing.lg,
        top: DcwSpacing.lg,
        // Above the keyboard, so the comment field is not hidden by it.
        bottom: MediaQuery.viewInsetsOf(context).bottom + DcwSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How was the wash?', style: context.text.headingMedium),
            const SizedBox(height: DcwSpacing.xs),
            Text(
              widget.booking.washerName == null
                  ? 'Your rating is shared with your washer.'
                  : '${widget.booking.washerName} will see this.',
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: DcwSpacing.lg),

            Row(
              children: [
                for (var star = 1; star <= 5; star++)
                  Semantics(
                    button: true,
                    label: '$star star${star == 1 ? '' : 's'}',
                    selected: _stars == star,
                    excludeSemantics: true,
                    child: IconButton(
                      iconSize: 40,
                      onPressed: _submitting
                          ? null
                          : () => setState(() => _stars = star),
                      icon: Icon(
                        star <= _stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: star <= _stars
                            ? colors.warning
                            : colors.textDisabled,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: DcwSpacing.md),
            DcwTextField(
              controller: _comment,
              label: 'Anything to add? (optional)',
              maxLines: 3,
              enabled: !_submitting,
            ),

            if (_error != null) ...[
              const SizedBox(height: DcwSpacing.md),
              Text(
                _error!,
                style: context.text.bodySmall.copyWith(color: colors.danger),
              ),
            ],

            const SizedBox(height: DcwSpacing.lg),
            Text(
              'You can rate a wash once.',
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: DcwSpacing.sm),
            DcwButton(
              label: 'Send rating',
              isFullWidth: true,
              isLoading: _submitting,
              onPressed: _stars == 0 || _submitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
