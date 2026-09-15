import 'dart:async';

import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The six digits the customer reads to their washer.
///
/// The washer cannot start or finish a job without hearing this, and until now
/// nothing in either app ever showed it: `app.rotate_and_get_booking_code` had
/// no caller outside the pgTAP suite. See DECISIONS.md D139.
///
/// Deliberately large, monospaced and widely spaced — it is read aloud across
/// a driveway, often through a mask or over traffic, and 6 and 8 have to be
/// told apart by someone who cannot see the screen.
class VerificationCodeCard extends ConsumerWidget {
  const VerificationCodeCard({
    required this.bookingId,
    required this.phase,
    super.key,
  });

  final String bookingId;
  final BookingCodePhase phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final key = (bookingId: bookingId, phase: phase);
    final code = ref.watch(bookingCodeProvider(key));

    final label = switch (phase) {
      BookingCodePhase.start => s.trackStartCodeLabel,
      BookingCodePhase.complete => s.trackCompleteCodeLabel,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DcwSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: DcwRadius.allLg,
        border: Border.all(color: colors.brand),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.text.label.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DcwSpacing.sm),
          switch (code) {
            AsyncData(:final value) => _Digits(value),
            AsyncError() => _Retry(
              message: s.trackCodeFailed,
              onRetry: () => ref.invalidate(bookingCodeProvider(key)),
            ),
            _ => const DcwShimmer(height: 44),
          },
          const SizedBox(height: DcwSpacing.sm),
          Text(
            s.trackCodeHint,
            style: context.text.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          if (code is AsyncData) ...[
            const SizedBox(height: DcwSpacing.xs),
            // Every fetch mints a new code and rewrites the hash, so this is
            // not a refresh — it replaces the one on screen. Which is the
            // point: a code misheard on a doorstep is asked for again.
            DcwButton(
              label: s.trackCodeAnother,
              variant: DcwButtonVariant.ghost,
              size: DcwButtonSize.sm,
              onPressed: () => ref.invalidate(bookingCodeProvider(key)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Digits extends StatelessWidget {
  const _Digits(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Spelled out, because a screen reader saying "four hundred and
      // eighty-two thousand" is not a code anyone can repeat.
      label: code.split('').join(' '),
      excludeSemantics: true,
      child: SelectableText(
        code,
        style: context.text.mono.copyWith(
          fontSize: 34,
          letterSpacing: 8,
          fontWeight: FontWeight.w600,
        ),
        onTap: () => unawaited(HapticFeedback.selectionClick()),
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onRetry,
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      child: Text(
        message,
        style: context.text.bodySmall.copyWith(color: context.colors.danger),
      ),
    );
  }
}
