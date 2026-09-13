import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the washer has earned, and where it is.
///
/// Every deduction is shown by name. A washer who sees only a net figure
/// smaller than the job was worth concludes the company is taking more than it
/// said, and the only answer to that is to never have hidden it.
class EarningsScreen extends ConsumerWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earnings = ref.watch(myEarningsProvider);
    final ledger = ref.watch(myLedgerProvider);
    final payouts = ref.watch(myPayoutsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: DcwAsyncView(
        isLoading: earnings.isLoading && earnings.value == null,
        hasError: earnings.hasError && earnings.value == null,
        isEmpty: false,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.lg),
          child: DcwShimmer(height: 180),
        ),
        error: (context) => DcwErrorState(
          title: 'Could not load your earnings',
          message: 'Check your connection and try again.',
          onRetry: () => ref.invalidate(myEarningsProvider),
        ),
        empty: (context) => const SizedBox.shrink(),
        loaded: (context) => RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(myEarningsProvider)
              ..invalidate(myLedgerProvider)
              ..invalidate(myPayoutsProvider);
          },
          child: _Body(
            earnings: earnings.value ?? const [],
            ledger: ledger.value ?? const [],
            payouts: payouts.value ?? const [],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.earnings,
    required this.ledger,
    required this.payouts,
  });

  final List<JobEarning> earnings;
  final List<LedgerEntry> ledger;
  final List<Payout> payouts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // The balance is the latest ledger line, not a sum of this page. Summing
    // fifty rows would silently be wrong the moment there are fifty-one.
    final balance = ledger.isEmpty
        ? Paise.zero
        : ledger.first.balanceAfterPaise;

    final unpaid = Paise.sum(
      earnings.where((e) => !e.isPaid).map((e) => e.netPaise),
    );
    final cashHeld = Paise.sum(
      ledger
          .where((entry) => entry.reason == 'cash_collected')
          .map((entry) => entry.amountPaise),
    );

    return ListView(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      children: [
        Container(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            borderRadius: DcwRadius.allLg,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your balance',
                style: context.text.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DcwSpacing.xxs),
              Text(
                DcwMoney.format(balance),
                style: context.text.displaySmall,
              ),
              const SizedBox(height: DcwSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: DcwSpacing.md),
              _Line(label: 'Not yet paid out', value: unpaid),
              if (cashHeld.value > 0) ...[
                const SizedBox(height: DcwSpacing.xs),
                _Line(
                  label: 'Cash you are holding',
                  value: cashHeld,
                  isDebit: true,
                ),
                const SizedBox(height: DcwSpacing.xs),
                Text(
                  'Cash you collected counts against what we owe you. Hand it '
                  'in and your next payout goes up by the same amount.',
                  style: context.text.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: DcwSpacing.xl),

        if (payouts.isNotEmpty) ...[
          Text('Payments to you', style: context.text.headingSmall),
          const SizedBox(height: DcwSpacing.sm),
          for (final payout in payouts) _PayoutRow(payout: payout),
          const SizedBox(height: DcwSpacing.xl),
        ],

        Text('Job by job', style: context.text.headingSmall),
        const SizedBox(height: DcwSpacing.sm),
        if (earnings.isEmpty)
          const DcwEmptyState(
            title: 'Nothing yet',
            message: 'Finish a job and it appears here.',
            icon: Icons.receipt_long_outlined,
          )
        else
          for (final earning in earnings) _EarningRow(earning: earning),
        const SizedBox(height: DcwSpacing.xxl),
      ],
    );
  }
}

class _EarningRow extends StatelessWidget {
  const _EarningRow({required this.earning});

  final JobEarning earning;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      margin: const EdgeInsets.only(bottom: DcwSpacing.sm),
      padding: const EdgeInsets.all(DcwSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: DcwRadius.allMd,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  earning.bookingCode ?? 'Job',
                  style: context.text.mono.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              Text(
                DcwMoney.format(earning.netPaise),
                style: context.text.bodyLarge,
              ),
            ],
          ),
          if (earning.hasDeductions) ...[
            const SizedBox(height: DcwSpacing.sm),
            _Deduction(label: 'Job value', value: earning.grossPaise),
            _Deduction(
              label: 'Platform commission',
              value: earning.commissionPaise,
              isDebit: true,
            ),
            _Deduction(
              label: 'GST on commission',
              value: earning.gstOnCommissionPaise,
              isDebit: true,
            ),
            // Named in full. "TCS" alone means nothing; the section it comes
            // from is what a washer's accountant will ask for.
            _Deduction(
              label: 'TCS (GST §52)',
              value: earning.tcsPaise,
              isDebit: true,
            ),
            _Deduction(
              label: 'TDS (income tax §194-O)',
              value: earning.tds194oPaise,
              isDebit: true,
            ),
          ],
          if (earning.isPaid) ...[
            const SizedBox(height: DcwSpacing.xs),
            Text(
              'Paid out',
              style: context.text.labelSmall.copyWith(color: colors.success),
            ),
          ],
        ],
      ),
    );
  }
}

class _Deduction extends StatelessWidget {
  const _Deduction({
    required this.label,
    required this.value,
    this.isDebit = false,
  });

  final String label;
  final Paise value;
  final bool isDebit;

  @override
  Widget build(BuildContext context) {
    if (value.value == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: DcwSpacing.xxs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.text.bodySmall.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ),
          Text(
            '${isDebit ? '− ' : ''}${DcwMoney.format(value)}',
            style: context.text.bodySmall.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayoutRow extends StatelessWidget {
  const _PayoutRow({required this.payout});

  final Payout payout;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final start = Ist.toIst(payout.periodStart);
    final end = Ist.toIst(payout.periodEnd);

    return Container(
      margin: const EdgeInsets.only(bottom: DcwSpacing.sm),
      padding: const EdgeInsets.all(DcwSpacing.md),
      decoration: BoxDecoration(
        color: payout.hasFailed ? colors.onDanger : colors.surfaceRaised,
        borderRadius: DcwRadius.allMd,
        border: Border.all(
          color: payout.hasFailed ? colors.danger : colors.border,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${start.day}/${start.month} – ${end.day}/${end.month}',
                  style: context.text.bodyMedium,
                ),
                Text(
                  payout.statusLabel,
                  style: context.text.bodySmall.copyWith(
                    color: payout.hasFailed
                        ? colors.danger
                        : colors.textSecondary,
                  ),
                ),
                // The bank reference, because "it says paid but I have not got
                // it" is a question only a UTR answers.
                if (payout.utr != null)
                  Text(
                    'Ref ${payout.utr}',
                    style: context.text.mono.copyWith(
                      color: colors.textDisabled,
                    ),
                  ),
                if (payout.failureReason != null)
                  Text(
                    payout.failureReason!,
                    style: context.text.bodySmall.copyWith(
                      color: colors.danger,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            DcwMoney.format(payout.amountPaise),
            style: context.text.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.isDebit = false,
  });

  final String label;
  final Paise value;
  final bool isDebit;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: context.text.bodyMedium.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
      Text(
        '${isDebit ? '− ' : ''}${DcwMoney.format(value)}',
        style: context.text.bodyMedium,
      ),
    ],
  );
}
