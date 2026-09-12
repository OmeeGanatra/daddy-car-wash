import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what the outbox tried to send, and answers however the test says.
class RecordingSender {
  final List<OutboxEntry> sent = [];
  final List<List<int>?> bytesSeen = [];

  /// Answers in order; the last answer repeats once the list runs out.
  List<Result<void>> answers = [const Result.ok(null)];
  int _index = 0;

  Future<Result<void>> call(OutboxEntry entry, List<int>? bytes) async {
    sent.add(entry);
    bytesSeen.add(bytes);
    final answer = answers[_index.clamp(0, answers.length - 1)];
    _index++;
    return answer;
  }
}

void main() {
  late InMemoryOutboxStore store;
  late RecordingSender sender;
  late Outbox outbox;

  setUp(() {
    store = InMemoryOutboxStore();
    sender = RecordingSender();
    outbox = Outbox(store: store, send: sender.call);
  });

  Future<OutboxEntry> tick(String itemId) => outbox.add(
    kind: OutboxKind.checklistTick,
    bookingId: 'b1',
    payload: {'item_id': itemId, 'is_done': true},
  );

  group('queueing', () {
    test('an added entry is pending and persisted', () async {
      await tick('c1');

      expect(outbox.pending, 1);
      expect(await store.load(), hasLength(1));
    });

    test('a flush sends oldest first', () async {
      await tick('c1');
      await tick('c2');
      await tick('c3');

      expect(await outbox.flush(), 3);
      expect(
        sender.sent.map((e) => e.payload['item_id']),
        ['c1', 'c2', 'c3'],
      );
      expect(outbox.pending, 0);
    });

    test('what was sent is gone from disk, not just from memory', () async {
      await tick('c1');
      await outbox.flush();

      expect(await store.load(), isEmpty);
    });
  });

  group('offline', () {
    test(
      'stops at the first entry rather than burning through the queue',
      () async {
        await tick('c1');
        await tick('c2');
        await tick('c3');
        sender.answers = [const Result.err(NetworkFailure.offline())];

        expect(await outbox.flush(), 0);
        // One attempt, not three: the first proved there is no connection.
        expect(sender.sent, hasLength(1));
        expect(outbox.pending, 3);
      },
    );

    test('being offline does not count against an entry', () async {
      await tick('c1');
      sender.answers = [const Result.err(NetworkFailure.offline())];

      await outbox.flush();
      await outbox.flush();
      await outbox.flush();

      expect(outbox.entries.single.attempts, 0);
      expect(outbox.dead, 0);
    });

    test('the queue drains once the connection returns', () async {
      await tick('c1');
      await tick('c2');
      sender.answers = [const Result.err(NetworkFailure.offline())];
      await outbox.flush();

      sender.answers = [const Result.ok(null)];
      expect(await outbox.flush(), 2);
      expect(outbox.pending, 0);
    });
  });

  group('refusals', () {
    test('"already done" settles rather than retrying forever', () async {
      // The tick landed before the connection dropped and the response never
      // came back. Retrying leaves a permanent badge on a washer who did
      // nothing wrong.
      await tick('c1');
      sender.answers = [const Result.err(ConflictFailure.illegalTransition())];

      // Resolved, not succeeded — it leaves the queue either way, which is
      // what the count reports and what clears the washer's badge.
      expect(await outbox.flush(), 1);
      expect(outbox.pending, 0);
      expect(outbox.entries, isEmpty);
    });

    test("a job that is no longer this washer's settles too", () async {
      await tick('c1');
      sender.answers = [const Result.err(NotFoundFailure('job'))];

      await outbox.flush();
      expect(outbox.entries, isEmpty);
    });

    test('an unexpected failure is retried, then dead-lettered', () async {
      await tick('c1');
      sender.answers = [const Result.err(UnexpectedFailure('boom'))];

      for (var i = 0; i < OutboxEntry.maxAttempts; i++) {
        await outbox.flush();
      }

      expect(outbox.dead, 1);
      expect(outbox.pending, 0);
      // Kept, not dropped: ops needs to see what a disputed job was missing.
      expect(outbox.entries, hasLength(1));
      expect(outbox.entries.single.lastError, 'unexpected');
    });

    test('a dead entry is not retried again', () async {
      await tick('c1');
      sender.answers = [const Result.err(UnexpectedFailure('boom'))];
      for (var i = 0; i < OutboxEntry.maxAttempts; i++) {
        await outbox.flush();
      }
      final attemptsMade = sender.sent.length;

      await outbox.flush();
      expect(sender.sent, hasLength(attemptsMade));
    });

    test('a dead entry can be acknowledged away', () async {
      await tick('c1');
      sender.answers = [const Result.err(UnexpectedFailure('boom'))];
      for (var i = 0; i < OutboxEntry.maxAttempts; i++) {
        await outbox.flush();
      }

      await outbox.discard(outbox.entries.single.id);
      expect(outbox.entries, isEmpty);
      expect(await store.load(), isEmpty);
    });
  });

  group('photographs', () {
    Future<OutboxEntry> photo() => outbox.add(
      kind: OutboxKind.photo,
      bookingId: 'b1',
      payload: {'phase': 'before', 'angle': 'front'},
      bytes: const [1, 2, 3, 4],
    );

    test(
      'bytes are stashed outside the queue and handed back on send',
      () async {
        await photo();

        expect(outbox.entries.single.payload['blob'], isA<String>());
        await outbox.flush();
        expect(sender.bytesSeen.single, [1, 2, 3, 4]);
      },
    );

    test('sent bytes are discarded rather than left on the device', () async {
      final entry = await photo();
      final handle = entry.payload['blob']! as String;

      await outbox.flush();
      expect(await store.readBytes(handle), isNull);
    });

    test(
      'bytes lost to a cleared cache dead-letter instead of looping',
      () async {
        final entry = await photo();
        await store.discardBytes(entry.payload['blob']! as String);

        for (var i = 0; i < OutboxEntry.maxAttempts; i++) {
          await outbox.flush();
        }

        expect(outbox.dead, 1);
        expect(outbox.entries.single.lastError, 'bytes missing');
        // Never handed to the server, because there was nothing to hand over.
        expect(sender.sent, isEmpty);
      },
    );

    test('discarding a dead photo reclaims its bytes', () async {
      final entry = await photo();
      final handle = entry.payload['blob']! as String;

      await outbox.discard(entry.id);
      expect(await store.readBytes(handle), isNull);
    });
  });

  group('encoding', () {
    test('round-trips through the string a device store would hold', () {
      final entries = [
        OutboxEntry(
          id: 'e1',
          kind: OutboxKind.photo,
          bookingId: 'b1',
          payload: const {'phase': 'after', 'blob': 'e1'},
          createdAt: DateTime.utc(2026, 9, 13, 10),
          attempts: 2,
          lastError: 'network.offline',
        ),
      ];

      final decoded = decodeOutbox(encodeOutbox(entries));

      expect(decoded, hasLength(1));
      expect(decoded.single.kind, OutboxKind.photo);
      expect(decoded.single.attempts, 2);
      expect(decoded.single.payload['phase'], 'after');
      expect(decoded.single.createdAt, DateTime.utc(2026, 9, 13, 10));
    });

    test('an unreadable queue yields an empty one rather than crashing', () {
      // A truncated write, or a queue from an older build. Losing it is bad;
      // crashing on every launch until the app is reinstalled is worse.
      expect(decodeOutbox('{not json'), isEmpty);
      expect(decodeOutbox('[{"id":"x"}]'), isEmpty);
      expect(decodeOutbox(null), isEmpty);
      expect(decodeOutbox(''), isEmpty);
    });
  });

  test('a flush already running is not started twice', () async {
    await tick('c1');
    await tick('c2');

    await Future.wait([outbox.flush(), outbox.flush()]);

    expect(sender.sent, hasLength(2));
  });
}
