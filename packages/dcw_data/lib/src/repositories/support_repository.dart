import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/earnings.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Raising and following a support conversation.
abstract interface class SupportRepository {
  /// This user's tickets, newest first, each with its messages.
  Future<Result<List<SupportTicket>>> myTickets();

  /// Opens a ticket. The subject and the first message are one act.
  Future<Result<String>> open({
    required String category,
    required String subject,
    required String body,
    String? bookingId,
  });

  /// Adds a message to an existing ticket.
  Future<Result<void>> reply(String ticketId, String body);
}

class SupabaseSupportRepository implements SupportRepository {
  const SupabaseSupportRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<SupportTicket>>> myTickets() => guard(() async {
    final rows = await _client
        .from('support_tickets')
        .select(
          'id, subject, status, priority, category, created_at, updated_at, '
          'booking_id, bookings(booking_code), '
          'ticket_messages(id, sender_id, body, created_at)',
        )
        .order('updated_at', ascending: false)
        .limit(30);

    return rows.map((row) {
      final booking = row['bookings'] as Map<String, dynamic>?;
      final messages =
          (row['ticket_messages'] as List<dynamic>? ?? const <dynamic>[])
              .cast<Map<String, dynamic>>()
              .map(TicketMessage.fromJson)
              .toList()
            // Oldest first: a conversation reads downwards, and PostgREST
            // makes no promise about the order of an embedded list.
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      return SupportTicket.fromJson({
        ...row,
        'booking_code': booking?['booking_code'],
        'messages': const <Map<String, dynamic>>[],
      }).copyWith(messages: messages);
    }).toList();
  });

  @override
  Future<Result<String>> open({
    required String category,
    required String subject,
    required String body,
    String? bookingId,
  }) => guard(() async {
    final result = await _client.rpc<Map<String, dynamic>>(
      'open_ticket',
      params: {
        'p_category': category,
        'p_subject': subject,
        'p_body': body,
        'p_booking_id': bookingId,
      },
    );
    return result['ticket_id']! as String;
  });

  @override
  Future<Result<void>> reply(String ticketId, String body) => guard(() async {
    await _client.rpc<void>(
      'reply_to_ticket',
      params: {
        'p_ticket_id': ticketId,
        'p_body': body,
      },
    );
  });
}

/// An in-memory ticket desk.
class FakeSupportRepository implements SupportRepository {
  FakeSupportRepository({List<SupportTicket>? tickets})
    : _tickets = [...?tickets];

  final List<SupportTicket> _tickets;

  /// Tickets opened through this fake, as (category, subject, body, bookingId).
  final List<(String, String, String, String?)> opened = [];

  /// Replies sent, as (ticketId, body).
  final List<(String, String)> replies = [];

  DcwFailure? nextFailure;
  DcwFailure? persistentFailure;

  void seed(SupportTicket ticket) => _tickets.add(ticket);

  DcwFailure? _take() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<List<SupportTicket>>> myTickets() async {
    final failure = _take();
    return failure != null ? Result.err(failure) : Result.ok([..._tickets]);
  }

  @override
  Future<Result<String>> open({
    required String category,
    required String subject,
    required String body,
    String? bookingId,
  }) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    opened.add((category, subject, body, bookingId));
    final id = 't${_tickets.length + 1}';
    _tickets.insert(
      0,
      SupportTicket(
        id: id,
        subject: subject,
        status: 'open',
        priority: 'normal',
        category: category,
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
        bookingId: bookingId,
        messages: [
          TicketMessage(
            id: 'm1',
            senderId: 'me',
            body: body,
            createdAt: DateTime.now().toUtc(),
          ),
        ],
      ),
    );
    return Result.ok(id);
  }

  @override
  Future<Result<void>> reply(String ticketId, String body) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    replies.add((ticketId, body));
    return const Result.ok(null);
  }
}
