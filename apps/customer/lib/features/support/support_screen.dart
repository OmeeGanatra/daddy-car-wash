import 'package:customer/features/support/ticket_status_label.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Get help, and follow what happened to it.
///
/// Conversations rather than a contact form. A form tells you nothing after
/// you send it, which is why the next thing someone does is send another one.
class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final tickets = ref.watch(myTicketsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.supportTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => NewTicketSheet.show(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.supportAsk),
      ),
      body: DcwAsyncView(
        isLoading: tickets.isLoading && tickets.value == null,
        hasError: tickets.hasError && tickets.value == null,
        isEmpty: (tickets.value ?? const []).isEmpty && !tickets.isLoading,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.lg),
          child: DcwShimmer(height: 120),
        ),
        error: (context) => DcwErrorState(
          title: s.supportLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(myTicketsProvider),
        ),
        empty: (context) => DcwEmptyState(
          title: s.supportEmptyTitle,
          message: s.supportEmptyBody,
          icon: Icons.support_agent_rounded,
        ),
        loaded: (context) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(myTicketsProvider),
          child: ListView.separated(
            padding: const EdgeInsets.all(DcwSpacing.lg),
            itemCount: tickets.value!.length,
            separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
            itemBuilder: (context, index) =>
                _TicketCard(ticket: tickets.value![index]),
          ),
        ),
      ),
    );
  }
}

class _TicketCard extends ConsumerStatefulWidget {
  const _TicketCard({required this.ticket});

  final SupportTicket ticket;

  @override
  ConsumerState<_TicketCard> createState() => _TicketCardState();
}

class _TicketCardState extends ConsumerState<_TicketCard> {
  final _reply = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final s = AppStrings.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });

    final result = await ref
        .read(supportRepositoryProvider)
        .reply(widget.ticket.id, _reply.text.trim());

    if (!mounted) return;
    result.fold(
      (_) {
        _reply.clear();
        setState(() => _sending = false);
        ref.invalidate(myTicketsProvider);
      },
      (failure) => setState(() {
        _sending = false;
        _error = switch (failure) {
          final ConflictFailure _ => s.supportClosedRefused,
          final DcwFailure f when f.code.startsWith('network') =>
            s.supportNotSent,
          _ => s.supportSendFailed,
        };
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final ticket = widget.ticket;

    return Container(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: DcwRadius.allLg,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(ticket.subject, style: context.text.headingSmall),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: DcwSpacing.sm,
                  vertical: DcwSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: ticket.isOpen
                      ? colors.surfaceSunken
                      : colors.onSuccess,
                  borderRadius: DcwRadius.allPill,
                ),
                child: Text(
                  ticketStatusLabel(s, ticket.status),
                  style: context.text.labelSmall.copyWith(
                    color: ticket.isOpen ? colors.brand : colors.success,
                  ),
                ),
              ),
            ],
          ),
          if (ticket.bookingCode != null) ...[
            const SizedBox(height: DcwSpacing.xxs),
            Text(
              ticket.bookingCode!,
              style: context.text.mono.copyWith(color: colors.textDisabled),
            ),
          ],
          const SizedBox(height: DcwSpacing.md),

          for (final message in ticket.messages) ...[
            Text(message.body, style: context.text.bodyMedium),
            const SizedBox(height: DcwSpacing.xs),
          ],

          if (!ticket.isClosed) ...[
            const SizedBox(height: DcwSpacing.md),
            DcwTextField(
              controller: _reply,
              label: s.supportAddMessage,
              enabled: !_sending,
              maxLines: 2,
              onChanged: (_) => setState(() {}),
            ),
            if (_error != null) ...[
              const SizedBox(height: DcwSpacing.xs),
              Text(
                _error!,
                style: context.text.bodySmall.copyWith(color: colors.danger),
              ),
            ],
            const SizedBox(height: DcwSpacing.sm),
            DcwButton(
              label: s.supportSend,
              isLoading: _sending,
              onPressed: _reply.text.trim().isEmpty || _sending ? null : _send,
            ),
          ] else ...[
            const SizedBox(height: DcwSpacing.sm),
            Text(
              s.supportClosed,
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Open a new conversation.
class NewTicketSheet extends ConsumerStatefulWidget {
  const NewTicketSheet({this.bookingId, super.key});

  final String? bookingId;

  static Future<bool?> show(BuildContext context, {String? bookingId}) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (context) => NewTicketSheet(bookingId: bookingId),
      );

  @override
  ConsumerState<NewTicketSheet> createState() => _NewTicketSheetState();
}

class _NewTicketSheetState extends ConsumerState<NewTicketSheet> {
  /// A method rather than a static map: the wire values are constant, the
  /// words are not — they depend on the reader's language, which a static
  /// field has no way to know.
  static Map<String, String> _categories(AppStrings s) => {
    'job': s.supportCategoryJob,
    'billing': s.supportCategoryBilling,
    'account': s.supportCategoryAccount,
    'other': s.supportCategoryOther,
  };

  String _category = 'job';
  final _subject = TextEditingController();
  final _body = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final s = AppStrings.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });

    final result = await ref
        .read(supportRepositoryProvider)
        .open(
          category: _category,
          subject: _subject.text.trim(),
          body: _body.text.trim(),
          bookingId: widget.bookingId,
        );

    if (!mounted) return;
    result.fold(
      (_) {
        ref.invalidate(myTicketsProvider);
        Navigator.of(context).pop(true);
      },
      (failure) => setState(() {
        _sending = false;
        _error = switch (failure) {
          final ConflictFailure _ => s.supportTooMany,
          final DcwFailure f when f.code.startsWith('network') =>
            s.rescheduleOffline,
          _ => s.supportSendFailed,
        };
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ready =
        _subject.text.trim().isNotEmpty && _body.text.trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(
        left: DcwSpacing.lg,
        right: DcwSpacing.lg,
        top: DcwSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + DcwSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.supportNewTitle, style: context.text.headingMedium),
            const SizedBox(height: DcwSpacing.lg),

            Wrap(
              spacing: DcwSpacing.sm,
              runSpacing: DcwSpacing.sm,
              children: [
                for (final entry in _categories(s).entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: _category == entry.key,
                    onSelected: _sending
                        ? null
                        : (_) => setState(() => _category = entry.key),
                  ),
              ],
            ),

            const SizedBox(height: DcwSpacing.lg),
            DcwTextField(
              controller: _subject,
              label: s.supportSubject,
              enabled: !_sending,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: DcwSpacing.md),
            DcwTextField(
              controller: _body,
              label: s.supportBody,
              maxLines: 4,
              enabled: !_sending,
              onChanged: (_) => setState(() {}),
            ),

            if (_error != null) ...[
              const SizedBox(height: DcwSpacing.md),
              Text(
                _error!,
                style: context.text.bodySmall.copyWith(
                  color: context.colors.danger,
                ),
              ),
            ],

            const SizedBox(height: DcwSpacing.lg),
            DcwButton(
              label: s.supportSend,
              isFullWidth: true,
              isLoading: _sending,
              onPressed: !ready || _sending ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}
