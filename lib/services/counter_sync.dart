import 'dhikr_history.dart';
import 'home_widget_service.dart';
import 'serial_task_queue.dart';
import 'storage_service.dart';

/// One immutable copy of everything the counter persists.
class CounterPersist {
  const CounterPersist({
    required this.beadMode,
    required this.beadCount,
    required this.roundCount,
    required this.lifetimeCount,
    required this.dailyCounts,
    required this.history,
  });

  final int beadMode;
  final int beadCount;
  final int roundCount;
  final int lifetimeCount;
  final Map<String, int> dailyCounts;
  final DhikrHistory history;
}

/// Serializes every write that touches the counter data (taps, widget taps and
/// backup imports) so they can never overwrite each other out of order.
///
/// * Snapshots are queued strictly in order.
/// * [importBackup] runs on the same queue and bumps a generation token
///   on success, so snapshots of the pre-import in-memory state that were
///   queued while the import was pending are dropped instead of overwriting
///   the freshly imported data.
/// * Widget taps are claimed, credited and acknowledged in one queued step
///   (see [consumeWidgetDelta]).
class CounterSync {
  CounterSync({StorageService? storage, HomeWidgetService? homeWidget})
      : storage = storage ?? StorageService(),
        homeWidget = homeWidget ?? HomeWidgetService();

  final StorageService storage;
  final HomeWidgetService homeWidget;
  final SerialTaskQueue _queue = SerialTaskQueue();
  int _generation = 0;
  // A widget delta may already be visible when the platform write fails.
  // Retry the same receipt without applying the delta a second time.
  ({int txn, CounterPersist data})? _pending;

  Future<void> _write(CounterPersist data) async {
    final pending = _pending;
    if (pending != null) _pending = (txn: pending.txn, data: data);
    await storage.saveCounterSnapshot(
      beadMode: data.beadMode,
      beadCount: data.beadCount,
      roundCount: data.roundCount,
      lifetimeCount: data.lifetimeCount,
      dailyCounts: data.dailyCounts,
      history: data.history,
      widgetTxn: pending?.txn,
    );
    _pending = null;
  }

  /// Queues [data] for persisting (and the optional home screen widget push).
  Future<void> saveSnapshot(CounterPersist data, {WidgetSnapshot? widget}) {
    final generation = _generation;
    return _queue.add(() async {
      if (generation != _generation) return; // stale: a restore replaced it
      await _write(data);
      if (widget != null) await homeWidget.syncSnapshot(widget);
    });
  }

  /// Imports [rawJson] after every earlier queued write finished.
  ///
  /// [adopt] runs inside the queue, right after the data hit the disk, and
  /// must replace the in-memory state synchronously. It throws away the old
  /// state, so nothing queued afterwards can persist it again.
  /// Throws [FormatException] (before touching anything) for invalid JSON.
  Future<TesbihSavedState> importBackup(
    String rawJson, {
    void Function(TesbihSavedState restored)? adopt,
  }) async {
    final parsed = StorageService.parseBackupJson(rawJson);
    await _queue.add(() async {
      final pending = _pending;
      if (pending != null) await _write(pending.data);
      await storage.saveAll(parsed);
      _generation++;
      adopt?.call(parsed);
    });
    return parsed;
  }

  /// Claims taps made on the home screen widget, lets [apply] credit them to
  /// the in-memory state (returning what to persist), saves, then acknowledges.
  ///
  /// Idempotent: the claim carries a transaction id that is stored together
  /// with the counters, so a claim that was already credited (app killed
  /// before the acknowledge) is acknowledged again without being re-applied.
  /// Returns the number of taps credited.
  Future<int> consumeWidgetDelta(
    CounterPersist Function(int delta) apply,
  ) async {
    var credited = 0;
    await _queue.add(() async {
      // A widget tap can land while we work: keep claiming until it is empty.
      for (var i = 0; i < 20; i++) {
        final claim = await homeWidget.claimPendingDelta();
        if (claim.delta <= 0) return;
        final lastTxn = await storage.loadLastWidgetTxn();
        if (claim.txn <= lastTxn) {
          await homeWidget.ackPendingDelta(claim.txn);
          continue;
        }
        if (_pending?.txn != claim.txn) {
          final data = apply(claim.delta);
          // The callback includes all taps up to this point. Older snapshots
          // queued while the native claim was pending must not overwrite it.
          _generation++;
          _pending = (txn: claim.txn, data: data);
        }
        await _write(_pending!.data);
        await homeWidget.ackPendingDelta(claim.txn);
        credited += claim.delta;
      }
    });
    return credited;
  }

  Future<void> drain() => _queue.drain();
}
