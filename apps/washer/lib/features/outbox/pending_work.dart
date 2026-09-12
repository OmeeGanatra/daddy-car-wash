import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Riverpod 3 keeps the family provider types out of the main barrel.
import 'package:riverpod/misc.dart' show ProviderFamily;
import 'package:washer/features/outbox/outbox_controller.dart';

/// Work the washer has done for one job that has not reached the server yet.
///
/// Two numbers matter and they are not the same. What the washer *did* decides
/// what the screen shows — a photograph they took must look taken, or they
/// will take it again. What the server *has* decides whether the job can be
/// completed, because the completion gate counts rows in the database and
/// nothing else. Conflating them produces the worst outcome: a screen that
/// says everything is ready and a button that refuses.
class PendingWork {
  const PendingWork({
    this.checklistTicks = const {},
    this.photos = const {},
    this.hasMovement = false,
  });

  /// Queued checklist changes, by item id.
  final Map<String, bool> checklistTicks;

  /// Queued photographs, by phase, as the angles captured.
  final Map<PhotoPhase, Set<PhotoAngle>> photos;

  /// A depart or arrive is waiting.
  final bool hasMovement;

  int get count =>
      checklistTicks.length +
      photos.values.fold<int>(0, (sum, angles) => sum + angles.length) +
      (hasMovement ? 1 : 0);

  bool get isEmpty => count == 0;

  Set<PhotoAngle> anglesFor(PhotoPhase phase) => photos[phase] ?? const {};
}

/// The queued work for one booking, derived from the outbox.
final ProviderFamily<PendingWork, String>
pendingWorkProvider = Provider.family<PendingWork, String>((ref, bookingId) {
  final entries = ref
      .watch(outboxProvider)
      .entries
      .where((e) => e.bookingId == bookingId && !e.isDead);

  final ticks = <String, bool>{};
  final photos = <PhotoPhase, Set<PhotoAngle>>{};
  var movement = false;

  for (final entry in entries) {
    switch (entry.kind) {
      case OutboxKind.checklistTick:
        ticks[entry.payload['item_id']! as String] =
            entry.payload['is_done']! as bool;
      case OutboxKind.photo:
        final phase = PhotoPhase.fromWire(entry.payload['phase']! as String);
        final angle = PhotoAngle.fromWire(entry.payload['angle']! as String);
        (photos[phase] ??= <PhotoAngle>{}).add(angle);
      case OutboxKind.depart:
      case OutboxKind.arrive:
        movement = true;
    }
  }

  return PendingWork(
    checklistTicks: ticks,
    photos: photos,
    hasMovement: movement,
  );
});
