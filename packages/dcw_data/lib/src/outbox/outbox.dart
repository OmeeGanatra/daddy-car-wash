import 'dart:convert';

import 'package:dcw_core/dcw_core.dart';
import 'package:meta/meta.dart';

/// Work a washer did while the phone had no signal.
///
/// Deliberately narrow. Only actions whose failure the washer does not need to
/// be present for are queued: ticking the checklist, photographing the car,
/// and the two movement steps. Starting and finishing a wash are never queued,
/// because both hinge on a code the customer reads aloud — a queued code that
/// turns out to be wrong fails when the washer has already driven away, and
/// the one thing that would have fixed it is asking again on the spot.
enum OutboxKind {
  checklistTick('checklist_tick'),
  photo('photo'),
  depart('depart'),
  arrive('arrive');

  const OutboxKind(this.wireName);
  final String wireName;

  static OutboxKind fromWire(String wire) =>
      OutboxKind.values.firstWhere((k) => k.wireName == wire);
}

/// One queued action.
@immutable
class OutboxEntry {
  const OutboxEntry({
    required this.id,
    required this.kind,
    required this.bookingId,
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
  });

  factory OutboxEntry.fromJson(Map<String, dynamic> json) => OutboxEntry(
    id: json['id'] as String,
    kind: OutboxKind.fromWire(json['kind'] as String),
    bookingId: json['booking_id'] as String,
    payload: Map<String, dynamic>.from(json['payload'] as Map),
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
    attempts: json['attempts'] as int? ?? 0,
    lastError: json['last_error'] as String?,
  );

  final String id;
  final OutboxKind kind;
  final String bookingId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;

  /// Given up on. Kept rather than dropped so the washer can be told, and so
  /// ops can see what a disputed job was missing.
  bool get isDead => attempts >= maxAttempts;

  static const int maxAttempts = 8;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.wireName,
    'booking_id': bookingId,
    'payload': payload,
    'created_at': createdAt.toIso8601String(),
    'attempts': attempts,
    if (lastError != null) 'last_error': lastError,
  };

  OutboxEntry withFailure(String error) => OutboxEntry(
    id: id,
    kind: kind,
    bookingId: bookingId,
    payload: payload,
    createdAt: createdAt,
    attempts: attempts + 1,
    lastError: error,
  );

  @override
  bool operator ==(Object other) =>
      other is OutboxEntry &&
      other.id == id &&
      other.attempts == attempts &&
      other.lastError == lastError;

  @override
  int get hashCode => Object.hash(id, attempts, lastError);
}

/// Where the queue survives an app restart.
abstract interface class OutboxStore {
  Future<List<OutboxEntry>> load();
  Future<void> save(List<OutboxEntry> entries);

  /// Keeps photo bytes out of the queue itself, which is small and rewritten
  /// on every change. Returns a handle the entry carries instead.
  Future<String> stashBytes(String id, List<int> bytes);
  Future<List<int>?> readBytes(String handle);
  Future<void> discardBytes(String handle);
}

/// Holds everything in memory. Used by tests, and by a debug build that should
/// not leave a washer's photographs on disk.
class InMemoryOutboxStore implements OutboxStore {
  final List<OutboxEntry> _entries = [];
  final Map<String, List<int>> _blobs = {};

  @override
  Future<List<OutboxEntry>> load() async => [..._entries];

  @override
  Future<void> save(List<OutboxEntry> entries) async {
    _entries
      ..clear()
      ..addAll(entries);
  }

  @override
  Future<String> stashBytes(String id, List<int> bytes) async {
    _blobs[id] = [...bytes];
    return id;
  }

  @override
  Future<List<int>?> readBytes(String handle) async => _blobs[handle];

  @override
  Future<void> discardBytes(String handle) async => _blobs.remove(handle);
}

/// What happened to one entry on a flush.
enum OutboxOutcome {
  /// Accepted by the server, or refused in a way that retrying cannot fix.
  settled,

  /// Still no connection. Left in the queue, attempts unchanged.
  offline,

  /// Failed for some other reason. Attempts incremented.
  failed,
}

/// Serialises queued work back to the server, oldest first.
///
/// Order matters and is not negotiable: a checklist tick queued before a
/// photo must be sent before it, because the server's completion gate counts
/// both and a washer watching the count go up out of order would not trust it.
class Outbox {
  // `store` reads better than `_store` at every call site, and the field is
  // private because nothing outside this class should reach the persistence.
  // ignore: prefer_initializing_formals
  Outbox({required OutboxStore store, required this.send}) : _store = store;

  final OutboxStore _store;

  /// Performs one entry against the server.
  final Future<Result<void>> Function(OutboxEntry entry, List<int>? bytes) send;

  List<OutboxEntry> _entries = [];
  bool _loaded = false;
  bool _flushing = false;

  List<OutboxEntry> get entries => List.unmodifiable(_entries);

  /// Entries still worth waiting for, which is what the washer is shown.
  int get pending => _entries.where((e) => !e.isDead).length;

  int get dead => _entries.where((e) => e.isDead).length;

  Future<void> load() async {
    if (_loaded) return;
    _entries = await _store.load();
    _loaded = true;
  }

  Future<OutboxEntry> add({
    required OutboxKind kind,
    required String bookingId,
    required Map<String, dynamic> payload,
    List<int>? bytes,
    DateTime? now,
  }) async {
    await load();
    final id =
        '${DateTime.now().toUtc().microsecondsSinceEpoch}'
        '-${_entries.length}';
    final body = bytes == null
        ? payload
        : {...payload, 'blob': await _store.stashBytes(id, bytes)};
    final entry = OutboxEntry(
      id: id,
      kind: kind,
      bookingId: bookingId,
      payload: body,
      createdAt: now ?? DateTime.now().toUtc(),
    );
    _entries = [..._entries, entry];
    await _store.save(_entries);
    return entry;
  }

  /// Sends what it can, returning how many entries left the queue.
  ///
  /// "Left the queue" rather than "succeeded": an entry the server refuses in
  /// a way retrying cannot fix is resolved too, and counting it as still
  /// pending would leave a washer with a badge that never clears.
  ///
  /// Stops at the first entry that is still offline rather than skipping it,
  /// which keeps the order intact — and there is no point trying the second
  /// entry when the first just proved there is no connection.
  Future<int> flush() async {
    if (_flushing) return 0;
    _flushing = true;
    try {
      await load();
      var resolved = 0;

      for (final entry in [..._entries]) {
        if (entry.isDead) continue;

        final bytes = entry.payload['blob'] is String
            ? await _store.readBytes(entry.payload['blob'] as String)
            : null;

        // A photo whose bytes are gone — cache cleared, storage reclaimed —
        // can never succeed. Dead-lettering it beats retrying forever.
        if (entry.payload['blob'] is String && bytes == null) {
          _entries = _replace(entry, entry.withFailure('bytes missing'));
          continue;
        }

        final result = await send(entry, bytes);
        final outcome = result.fold(
          (_) => OutboxOutcome.settled,
          _classify,
        );

        switch (outcome) {
          case OutboxOutcome.settled:
            _entries = _entries.where((e) => e.id != entry.id).toList();
            if (entry.payload['blob'] is String) {
              await _store.discardBytes(entry.payload['blob'] as String);
            }
            resolved++;
          case OutboxOutcome.offline:
            await _store.save(_entries);
            return resolved;
          case OutboxOutcome.failed:
            _entries = _replace(
              entry,
              entry.withFailure(result.failureOrNull!.code),
            );
        }
      }

      await _store.save(_entries);
      return resolved;
    } finally {
      _flushing = false;
    }
  }

  /// Drops a dead entry the washer has acknowledged.
  Future<void> discard(String id) async {
    final entry = _entries.where((e) => e.id == id).firstOrNull;
    if (entry == null) return;
    if (entry.payload['blob'] is String) {
      await _store.discardBytes(entry.payload['blob'] as String);
    }
    _entries = _entries.where((e) => e.id != id).toList();
    await _store.save(_entries);
  }

  List<OutboxEntry> _replace(OutboxEntry old, OutboxEntry updated) => [
    for (final e in _entries)
      if (e.id == old.id) updated else e,
  ];

  /// A refusal the server will give again is not worth retrying.
  ///
  /// "Already done" is the common one: a tick that landed before the
  /// connection dropped, whose response never came back. Retrying it forever
  /// would leave a permanent badge on a washer who did nothing wrong.
  static OutboxOutcome _classify(DcwFailure failure) => switch (failure) {
    final NetworkFailure _ => OutboxOutcome.offline,
    final NotFoundFailure _ => OutboxOutcome.settled,
    final ConflictFailure _ => OutboxOutcome.settled,
    final ValidationFailure _ => OutboxOutcome.settled,
    _ => OutboxOutcome.failed,
  };
}

/// Convenience for a store that keeps the queue in a single string.
///
/// Separated from the platform so the encoding is testable without a device.
String encodeOutbox(List<OutboxEntry> entries) =>
    jsonEncode([for (final e in entries) e.toJson()]);

List<OutboxEntry> decodeOutbox(String? raw) {
  if (raw == null || raw.isEmpty) return [];
  try {
    return [
      for (final item in jsonDecode(raw) as List<dynamic>)
        OutboxEntry.fromJson(item as Map<String, dynamic>),
    ];
  }
  // A queue we cannot parse is a queue from an older build, or a truncated
  // write. Losing it is bad; crashing the app on every launch is worse, and
  // the washer can redo the work.
  // ignore: avoid_catches_without_on_clauses
  catch (_) {
    return [];
  }
}
