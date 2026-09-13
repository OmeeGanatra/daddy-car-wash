import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:washer/features/jobs/job_duration.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// A live offer, with the time left to answer it.
///
/// Shows what a washer needs to decide and nothing they are not entitled to:
/// the neighbourhood rather than the doorstep, and the registration plate only
/// once the job is theirs. The countdown is the server's deadline, so an offer
/// that lapsed while the phone was asleep opens already expired rather than
/// appearing to have time left.
class OfferCard extends StatelessWidget {
  const OfferCard({
    required this.offer,
    required this.onAccept,
    required this.onDecline,
    required this.onExpired,
    this.isBusy = false,
    super.key,
  });

  final JobOffer offer;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onExpired;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final job = offer.job;

    return Container(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: DcwRadius.allLg,
        border: Border.all(color: colors.brand, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.offerNew,
                      style: context.text.labelSmall.copyWith(
                        color: colors.brand,
                      ),
                    ),
                    const SizedBox(height: DcwSpacing.xxs),
                    Text(job.serviceName, style: context.text.headingSmall),
                  ],
                ),
              ),
              DcwCountdownRing(
                deadline: offer.expiresAt,
                total: offer.expiresAt.difference(offer.offeredAt),
                onExpired: onExpired,
              ),
            ],
          ),
          const SizedBox(height: DcwSpacing.lg),
          _Row(
            icon: Icons.directions_car_rounded,
            label: '${job.vehicleLabel} · ${job.vehicleClass.label}',
          ),
          _Row(
            icon: Icons.place_outlined,
            label: job.addressLabel,
          ),
          _Row(
            icon: Icons.schedule_rounded,
            label:
                '${context.timeOf(job.scheduledStart)} · '
                '${jobDuration(s, job.durationMinutes)}',
          ),
          if (job.cashToCollect.value > 0)
            _Row(
              icon: Icons.payments_outlined,
              label: s.offerCollectCash(DcwMoney.format(job.cashToCollect)),
              emphasis: true,
            ),
          const SizedBox(height: DcwSpacing.lg),
          Row(
            children: [
              Expanded(
                child: DcwButton(
                  label: s.offerDecline,
                  onPressed: isBusy ? null : onDecline,
                  variant: DcwButtonVariant.ghost,
                ),
              ),
              const SizedBox(width: DcwSpacing.md),
              Expanded(
                flex: 2,
                child: DcwButton(
                  label: s.offerAccept,
                  onPressed: isBusy ? null : onAccept,
                  isLoading: isBusy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, this.emphasis = false});

  final IconData icon;
  final String label;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: DcwSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: emphasis ? colors.warning : colors.textSecondary,
          ),
          const SizedBox(width: DcwSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: context.text.bodyMedium.copyWith(
                color: emphasis ? colors.warning : colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
