import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Work waiting to reach the server, and when to try again.
///
/// There is no connectivity plugin behind this. A washer in a basement car
/// park is not offline in a way any platform API reports reliably, and a flush
/// that simply fails costs one request. So it retries on a timer while
/// anything is queued, and immediately whenever the app comes back to the
/// foreground — which is what usually coincides with walking outside.
class OutboxController extends Notifier<OutboxSummary>
    with WidgetsBindingObserver {
  Outbox? _outbox;
  Timer? _timer;

  /// Completes once the store is open.
  ///
  /// Every public method awaits this. Without it, an action taken in the
  /// second before the store finished opening was dropped on the floor — the
  /// washer saw a tap do nothing and had no way to tell that from success.
  late final Future<void> _ready;

  @override
  OutboxSummary build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _timer?.cancel();
    });
    _ready = _init();
    return const OutboxSummary();
  }

  Future<void> _init() async {
    final store = await ref.read(outboxStoreProvider.future);
    _outbox = Outbox(store: store, send: _send);
    await _outbox!.load();
    _publish();
    await _flushNow();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(flush());
  }

  Future<void> flush() async {
    await _ready;
    await _flushNow();
  }

  Future<void> _flushNow() async {
    final outbox = _outbox;
    if (outbox == null) return;

    final resolved = await outbox.flush();
    if (resolved > 0) _invalidateTouched(outbox);
    _publish();
    _scheduleRetry();
  }

  /// Queues one action, and tries it immediately.
  ///
  /// Queue-then-send rather than send-then-queue-on-failure: if the app dies
  /// between the send and the write, the work is lost, and the washer has no
  /// way of knowing which of the two happened.
  Future<void> enqueue({
    required OutboxKind kind,
    required String bookingId,
    required Map<String, dynamic> payload,
    List<int>? bytes,
  }) async {
    await _ready;
    final outbox = _outbox;
    if (outbox == null) return;

    await outbox.add(
      kind: kind,
      bookingId: bookingId,
      payload: payload,
      bytes: bytes,
    );
    _publish();
    await _flushNow();
  }

  Future<void> discard(String id) async {
    await _ready;
    await _outbox?.discard(id);
    _publish();
  }

  Future<Result<void>> _send(OutboxEntry entry, List<int>? bytes) {
    final repo = ref.read(washerJobRepositoryProvider);
    return switch (entry.kind) {
      OutboxKind.checklistTick => repo.setChecklistItem(
        entry.payload['item_id']! as String,
        isDone: entry.payload['is_done']! as bool,
      ),
      OutboxKind.photo =>
        repo
            .uploadPhoto(
              bookingId: entry.bookingId,
              phase: PhotoPhase.fromWire(entry.payload['phase']! as String),
              angle: PhotoAngle.fromWire(entry.payload['angle']! as String),
              bytes: bytes ?? const [],
            )
            .then((result) => result.map((_) {})),
      OutboxKind.depart => repo.depart(entry.bookingId),
      OutboxKind.arrive => repo.arrive(entry.bookingId),
    };
  }

  /// Refreshes whatever the drained entries changed.
  void _invalidateTouched(Outbox outbox) {
    final stillQueued = outbox.entries.map((e) => e.bookingId).toSet();
    for (final bookingId in _touched.difference(stillQueued)) {
      ref
        ..invalidate(washerJobProvider(bookingId))
        ..invalidate(jobChecklistProvider(bookingId))
        ..invalidate(jobPhotosProvider(bookingId));
    }
    _touched
      ..clear()
      ..addAll(stillQueued);
    ref.invalidate(myJobsProvider);
  }

  final Set<String> _touched = {};

  void _publish() {
    final outbox = _outbox;
    if (outbox == null) return;
    _touched.addAll(outbox.entries.map((e) => e.bookingId));
    state = OutboxSummary(
      pending: outbox.pending,
      dead: outbox.dead,
      entries: outbox.entries,
    );
  }

  void _scheduleRetry() {
    _timer?.cancel();
    if (state.pending == 0) return;
    final interval = ref.read(outboxRetryIntervalProvider);
    if (interval == null) return;
    _timer = Timer(interval, () => unawaited(flush()));
  }
}

/// What the washer is told about work that has not landed yet.
@immutable
class OutboxSummary {
  const OutboxSummary({
    this.pending = 0,
    this.dead = 0,
    this.entries = const [],
  });

  final int pending;
  final int dead;
  final List<OutboxEntry> entries;

  bool get isClear => pending == 0 && dead == 0;
}

/// How long to wait before trying a stuck queue again.
///
/// Injectable, and null means "never". Widget tests set null so a queue left
/// deliberately undrained does not leave a timer pending after the test ends;
/// the retry itself is exercised by one test that sets a short interval and
/// watches the queue drain.
final Provider<Duration?> outboxRetryIntervalProvider = Provider<Duration?>(
  (ref) => const Duration(seconds: 20),
);

/// Overridden in tests with an in-memory store, and in bootstrap with the
/// device one, because opening it needs an async call the provider graph
/// should not block on.
final FutureProvider<OutboxStore> outboxStoreProvider =
    FutureProvider<OutboxStore>(
      (ref) async => throw StateError(
        'outboxStoreProvider must be overridden before the app runs',
      ),
    );

final NotifierProvider<OutboxController, OutboxSummary> outboxProvider =
    NotifierProvider<OutboxController, OutboxSummary>(OutboxController.new);
