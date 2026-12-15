import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tesbih_3d/services/counter_sync.dart';
import 'package:tesbih_3d/services/dhikr_history.dart';
import 'package:tesbih_3d/services/home_widget_service.dart';
import 'package:tesbih_3d/services/storage_service.dart';

/// Dart model of the native claim/ack protocol in ImameWidgetProvider.
class FakeNativeWidget {
  int pending = 0;
  int inflight = 0;
  int inflightTxn = 0;
  int lastTxn = 0;
  int acks = 0;
  bool failAck = false;

  void tap([int n = 1]) => pending += n;

  Future<Object?> handle(MethodCall call) async {
    switch (call.method) {
      case 'claimPendingDelta':
        if (inflight == 0 && pending > 0) {
          inflight = pending;
          pending = 0;
          inflightTxn = ++lastTxn;
        }
        return {'delta': inflight, 'txn': inflightTxn};
      case 'ackPendingDelta':
        if (failAck) throw PlatformException(code: 'x');
        acks++;
        if ((call.arguments as Map)['txn'] == inflightTxn) {
          inflight = 0;
        }
        return null;
    }
    return null;
  }
}

String backup({int bead = 5, int round = 1, int life = 500}) =>
    '{"app":"imame","schemaVersion":1,"beadCount":$bead,"roundCount":$round,'
    '"lifetimeCount":$life,"dhikrHistory":{"days":{"2026-12-01":{"a":$life}}}}';

CounterPersist persist(int life, {String id = 'x'}) => CounterPersist(
      beadMode: 33,
      beadCount: life % 33,
      roundCount: life ~/ 33,
      lifetimeCount: life,
      dailyCounts: const {},
      history: DhikrHistory.empty.record(id, DateTime(2026, 12, 1), amount: life),
    );

class FailOnceStorage extends StorageService {
  bool fail = true;

  @override
  Future<void> saveCounterSnapshot({
    int beadMode = 33,
    required int beadCount,
    required int roundCount,
    required int lifetimeCount,
    required Map<String, int> dailyCounts,
    DhikrHistory? history,
    int? widgetTxn,
  }) async {
    if (fail) {
      fail = false;
      throw StateError('disk full');
    }
    await super.saveCounterSnapshot(
      beadMode: beadMode,
      beadCount: beadCount,
      roundCount: roundCount,
      lifetimeCount: lifetimeCount,
      dailyCounts: dailyCounts,
      history: history,
      widgetTxn: widgetTxn,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeNativeWidget native;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    native = FakeNativeWidget();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(HomeWidgetService.channel, native.handle);
  });

  group('backup import vs queued counter writes', () {
    test('a snapshot queued behind an import cannot overwrite imported data',
        () async {
      final sync = CounterSync();
      final first = sync.saveSnapshot(persist(9));
      final imported = sync.importBackup(backup());
      // A tap (old in-memory state) lands while the import is pending.
      final stale = sync.saveSnapshot(persist(10));
      await Future.wait([first, imported, stale]);
      final loaded = await StorageService().load();
      expect(loaded.lifetimeCount, 500);
      expect(loaded.beadCount, 5);
      expect(loaded.roundCount, 1);
      expect(loaded.history.days['2026-12-01'], {'a': 500});
    });

    test('adopt runs inside the queue and later snapshots persist again',
        () async {
      final sync = CounterSync();
      var adopted = 0;
      await sync.importBackup(backup(),
          adopt: (s) => adopted = s.lifetimeCount);
      expect(adopted, 500);
      await sync.saveSnapshot(persist(501));
      expect((await StorageService().load()).lifetimeCount, 501);
    });

    test('invalid backup throws and leaves queued writes alone', () async {
      final sync = CounterSync();
      await sync.saveSnapshot(persist(7));
      await expectLater(
          sync.importBackup('not json'), throwsA(isA<FormatException>()));
      await sync.saveSnapshot(persist(8));
      expect((await StorageService().load()).lifetimeCount, 8);
    });
  });

  test('legacy receipt survives new writes and backup import', () async {
    SharedPreferences.setMockInitialValues({
      'imame_widget_txn': 42,
      'imame_lifetime_count': 17,
    });
    final sync = CounterSync();
    expect((await sync.storage.load()).lifetimeCount, 17);
    await sync.saveSnapshot(persist(18));
    expect((await StorageService().load()).lifetimeCount, 18);
    expect(await StorageService().loadLastWidgetTxn(), 42);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().difference({'imame_widget_txn', 'imame_lifetime_count'}).length, 1);
    await sync.importBackup(backup());
    expect(await StorageService().loadLastWidgetTxn(), 42);
    expect((await StorageService().load()).lifetimeCount, 500);
  });

  test('tap during widget claim cannot overwrite the combined count', () async {
    final sync = CounterSync();
    native.tap(2);
    final claim = sync.consumeWidgetDelta((d) => persist(1 + d));
    final tap = sync.saveSnapshot(persist(1));
    await Future.wait([claim, tap]);
    expect((await sync.storage.load()).lifetimeCount, 3);
    expect(await sync.storage.loadLastWidgetTxn(), 1);
  });

  test('failed write retries the same claim without double credit', () async {
    final sync = CounterSync(storage: FailOnceStorage());
    native.tap(3);
    var count = 0;
    CounterPersist apply(int delta) => persist(count += delta);
    await expectLater(sync.consumeWidgetDelta(apply), throwsStateError);
    expect(native.acks, 0);
    expect(await sync.storage.loadLastWidgetTxn(), 0);
    await sync.consumeWidgetDelta(apply);
    expect(count, 3);
    expect(native.acks, 1);
    expect((await sync.storage.load()).lifetimeCount, 3);
    expect(await sync.storage.loadLastWidgetTxn(), 1);
  });

  group('home screen widget taps', () {
    test('are credited exactly once and acknowledged', () async {
      final sync = CounterSync();
      native.tap(3);
      var applied = 0;
      final n = await sync.consumeWidgetDelta((d) {
        applied += d;
        return persist(3);
      });
      expect(n, 3);
      expect(applied, 3);
      expect(native.inflight, 0);
      expect(await StorageService().loadLastWidgetTxn(), 1);
      // Nothing left: a second consume credits nothing.
      expect(await sync.consumeWidgetDelta((d) => persist(99)), 0);
    });

    test('a claim that was saved but not acknowledged is not applied twice',
        () async {
      final sync = CounterSync();
      native.tap(4);
      native.failAck = true; // app "dies" before the ack reaches native
      await sync.consumeWidgetDelta((d) => persist(4));
      expect(native.inflight, 4);
      // Next launch: same claim comes back, but its txn is already stored.
      native.failAck = false;
      var applied = 0;
      final n = await sync.consumeWidgetDelta((d) {
        applied += d;
        return persist(8);
      });
      expect(n, 0);
      expect(applied, 0);
      expect(native.inflight, 0);
      expect((await StorageService().load()).lifetimeCount, 4);
    });

    test('taps arriving after a claim are kept for the next claim', () async {
      final sync = CounterSync();
      native.tap(2);
      final seen = <int>[];
      final f = sync.consumeWidgetDelta((d) {
        seen.add(d);
        if (seen.length == 1) native.tap(5); // tap while we are crediting
        return persist(2);
      });
      expect(await f, 7);
      expect(seen, [2, 5]);
      expect(native.pending, 0);
      expect(native.inflight, 0);
    });

    test('a crash before saving re-delivers the same taps', () async {
      final sync = CounterSync();
      native.tap(6);
      // apply throws = app died before persisting
      await expectLater(
        sync.consumeWidgetDelta((d) => throw StateError('boom')),
        throwsStateError,
      );
      expect(native.inflight, 6);
      var applied = 0;
      await sync.consumeWidgetDelta((d) {
        applied += d;
        return persist(6);
      });
      expect(applied, 6);
      expect(native.inflight, 0);
    });

    test('widget claim waits for a pending import', () async {
      final sync = CounterSync();
      native.tap(2);
      final order = <String>[];
      final imp = sync
          .importBackup(backup(), adopt: (_) => order.add('adopt'))
          .then((_) => order.add('import-done'));
      final cons = sync.consumeWidgetDelta((d) {
        order.add('apply');
        return persist(502);
      });
      await Future.wait([imp, cons]);
      expect(order.indexOf('adopt'), lessThan(order.indexOf('apply')));
    });
  });
}
