import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tesbih_3d/l10n/app_strings.dart';
import 'package:tesbih_3d/models/engraving_config.dart';
import 'package:tesbih_3d/models/tesbih_theme.dart';
import 'package:tesbih_3d/services/dhikr_history.dart';
import 'package:tesbih_3d/services/storage_service.dart';
import 'package:tesbih_3d/services/tesbih_physics.dart';
import 'package:tesbih_3d/widgets/stats_sheet.dart';

const _tr = AppStrings(AppLanguage.tr);

void main() {
  // 2026-12-01 is a Tuesday.
  final tue = DateTime(2026, 12, 1, 9, 30);

  group('DhikrHistory record / undo', () {
    test('records per dhikr per day', () {
      var h = DhikrHistory.empty;
      h = h.record('salavat', tue, titleTr: 'Salavat', titleEn: 'Durood');
      h = h.record('salavat', tue);
      h = h.record('tevhid', tue, amount: 5);
      h = h.record('salavat', DateTime(2026, 11, 30));
      expect(h.days['2026-12-01'], {'salavat': 2, 'tevhid': 5});
      expect(h.days['2026-11-30'], {'salavat': 1});
      expect(h.dayTotal(tue), 7);
      expect(h.titles['salavat'], ['Salavat', 'Durood']);
    });

    test('undo decrements the current dhikr and cleans empty entries', () {
      var h = DhikrHistory.empty
          .record('a', tue)
          .record('a', tue)
          .record('b', tue);
      h = h.undo('a', tue);
      expect(h.days['2026-12-01'], {'a': 1, 'b': 1});
      h = h.undo('a', tue);
      expect(h.days['2026-12-01'], {'b': 1});
      // 'a' has nothing left: falls back to the other dhikr of the day.
      h = h.undo('a', tue);
      expect(h.days.containsKey('2026-12-01'), isFalse);
      // Nothing to undo: no-op, never negative.
      expect(h.undo('a', tue).days, isEmpty);
    });

    test('counter reset does not alter history', () {
      final physics = TesbihPhysics();
      var h = DhikrHistory.empty;
      for (var i = 0; i < 10; i++) {
        physics.stepForward();
        h = h.record('salavat', tue);
      }
      final before = h.toJson().toString();
      physics.reset();
      expect(physics.count, 0);
      expect(h.toJson().toString(), before);
      expect(h.dayTotal(tue), 10);
    });

    test('undoOne from the physics engine pairs with history.undo', () {
      final physics = TesbihPhysics();
      var h = DhikrHistory.empty;
      for (var i = 0; i < 3; i++) {
        physics.stepForward();
        h = h.record('x', tue);
      }
      final ev = physics.undoOne();
      expect(ev?.type, TesbihEventType.undone);
      h = h.undo('x', tue);
      expect(h.dayTotal(tue), 2);
      expect(physics.lifetimeCount, 2);
    });
  });

  group('DhikrHistory periods and aggregation', () {
    test('week starts Monday and ends Sunday', () {
      final start = DhikrHistory.periodStart(StatsPeriod.week, tue);
      expect(start, DateTime(2026, 11, 30));
      expect(DhikrHistory.periodEnd(StatsPeriod.week, start),
          DateTime(2026, 12, 6));
      // Sunday still belongs to the week that began on Monday.
      expect(DhikrHistory.periodStart(StatsPeriod.week, DateTime(2026, 12, 6)),
          DateTime(2026, 11, 30));
      // Monday is its own start.
      expect(DhikrHistory.periodStart(StatsPeriod.week, DateTime(2026, 11, 30)),
          DateTime(2026, 11, 30));
      expect(
        DhikrHistory.shiftPeriod(StatsPeriod.week, start, -1),
        DateTime(2026, 11, 23),
      );
    });

    test('month lengths incl. leap year and shifts across years', () {
      int len(int y, int m) => DhikrHistory.periodEnd(
              StatsPeriod.month, DateTime(y, m, 1))
          .day;
      expect(len(2026, 12), 31);
      expect(len(2026, 11), 30);
      expect(len(2026, 2), 28);
      expect(len(2028, 2), 29);
      expect(DhikrHistory.shiftPeriod(StatsPeriod.month, DateTime(2026, 1, 1), -1),
          DateTime(2025, 12, 1));
      expect(DhikrHistory.shiftPeriod(StatsPeriod.month, DateTime(2026, 12, 1), 1),
          DateTime(2027, 1, 1));
    });

    test('day / week / month totals and per-dhikr split', () {
      var h = DhikrHistory.empty;
      h = h.record('a', DateTime(2026, 11, 29), amount: 4); // Sun, prev week
      h = h.record('a', DateTime(2026, 11, 30), amount: 10); // Mon
      h = h.record('b', DateTime(2026, 12, 1), amount: 6); // Tue
      h = h.record('a', DateTime(2026, 12, 6), amount: 2); // Sun
      h = h.record('b', DateTime(2026, 12, 7), amount: 100); // next week

      final wStart = DateTime(2026, 11, 30);
      final wEnd = DhikrHistory.periodEnd(StatsPeriod.week, wStart);
      expect(h.dhikrTotals(wStart, wEnd), {'a': 12, 'b': 6});
      expect(h.rangeTotal(wStart, wEnd), 18);
      expect(h.dailyTotals(wStart, 7), [10, 6, 0, 0, 0, 0, 2]);

      final mStart = DateTime(2026, 12, 1);
      final mEnd = DhikrHistory.periodEnd(StatsPeriod.month, mStart);
      expect(h.rangeTotal(mStart, mEnd), 6 + 2 + 100);
      expect(h.rangeTotal(DateTime(2026, 11, 1), DateTime(2026, 11, 30)), 14);

      expect(h.dhikrTotals(tue, tue), {'b': 6});
    });

    test('prunes entries older than 400 days and unused titles', () {
      var h = DhikrHistory.empty;
      final old = DateTime(2026, 12, 1).subtract(const Duration(days: 401));
      final edge = DateTime(2026, 12, 1).subtract(const Duration(days: 399));
      h = DhikrHistory(days: {
        StorageService.dateKey(old): {'gone': 5},
        StorageService.dateKey(edge): {'kept': 3},
      }, titles: {
        'gone': ['G', 'G'],
        'kept': ['K', 'K'],
      });
      final p = h.pruned(now: DateTime(2026, 12, 1));
      expect(p.days.length, 1);
      expect(p.days.containsKey(StorageService.dateKey(edge)), isTrue);
      expect(p.titles.keys, ['kept']);
      // Recording prunes too.
      final r = h.record('x', DateTime(2026, 12, 1));
      expect(r.days.containsKey(StorageService.dateKey(old)), isFalse);
    });

    test('migrates old daily totals into the legacy bucket', () {
      final m = DhikrHistory.migrateFromDaily({
        StorageService.dateKey(DateTime.now()): 12,
      });
      expect(m.dayTotal(DateTime.now()), 12);
      expect(m.days.values.first, {DhikrHistory.legacyId: 12});
    });
  });

  group('Persistence and backup', () {
    TesbihSavedState stateWith(DhikrHistory h) => TesbihSavedState(
          themeId: 'oltu',
          dhikrId: 'salavat',
          beadMode: 33,
          beadCount: 1,
          roundCount: 0,
          lifetimeCount: 1,
          soundEnabled: true,
          hapticsEnabled: true,
          tapToCountEnabled: true,
          patinaEnabled: true,
          tasselStyle: TasselStyle.silverKazaz,
          tasselTip: TasselTip.drop,
          language: AppLanguage.tr,
          engraving: EngravingConfig.initial,
          customDhikrs: const [],
          atmosphere: StudioAtmosphere.museum,
          backdrop: StudioBackdrop.velvet,
          cordColor: CordColorOption.auto,
          cutStyle: BeadCutStyle.auto,
          inlayEnabled: false,
          zenModeEnabled: true,
          tiltLightEnabled: true,
          volumeKeyCountEnabled: true,
          dailyCounts: const {},
          history: h,
        );

    test('backup round-trip keeps history incl. titles', () {
      final now = DateTime.now();
      final h = DhikrHistory.empty
          .record('c_1', now, amount: 3, titleTr: 'Özel', titleEn: 'Custom')
          .record('salavat', now, amount: 7);
      final raw = StorageService.parseBackupJson(
        json.encode(stateWith(h).toBackupJson()),
      );
      expect(raw.history.dayTotal(now), 10);
      expect(raw.history.days[StorageService.dateKey(now)],
          {'c_1': 3, 'salavat': 7});
      expect(raw.history.titles['c_1'], ['Özel', 'Custom']);
    });

    test('old backup without dhikrHistory still imports (seeded from daily)',
        () {
      final today = StorageService.dateKey(DateTime.now());
      final old = '{"app":"imame","schemaVersion":1,"lifetimeCount":9,'
          '"dailyCounts":{"$today":9}}';
      final parsed = StorageService.parseBackupJson(old);
      expect(parsed.lifetimeCount, 9);
      expect(parsed.history.dayTotal(DateTime.now()), 9);
      expect(parsed.history.days[today], {DhikrHistory.legacyId: 9});
    });

    test('garbage history is ignored without failing the import', () {
      final parsed = StorageService.parseBackupJson(
          '{"app":"imame","lifetimeCount":1,"dhikrHistory":{"days":{"x":5,'
          '"2026-12-01":{"a":"no","b":2}},"titles":7}}');
      expect(parsed.history.days.length, 1);
      expect(parsed.history.days.values.first, {'b': 2});
    });

    test('storage saves and loads history; old prefs migrate', () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.saveCounterSnapshot(
        beadCount: 1,
        roundCount: 0,
        lifetimeCount: 2,
        dailyCounts: {StorageService.dateKey(now): 2},
        history: DhikrHistory.empty.record('salavat', now, amount: 2),
      );
      final loaded = await storage.load();
      expect(loaded.history.dayTotal(now), 2);

      // Pre-upgrade install: daily totals exist, no history key.
      SharedPreferences.setMockInitialValues({
        'imame_daily_counts': '{"${StorageService.dateKey(now)}":5}',
      });
      final migrated = await StorageService().load();
      expect(migrated.history.days[StorageService.dateKey(now)],
          {DhikrHistory.legacyId: 5});

      // Export then import restores history.
      final json = await storage.exportBackupJson();
      SharedPreferences.setMockInitialValues({});
      final target = StorageService();
      await target.importBackupJson(json);
      expect((await target.load()).history.dayTotal(now), 5);
    });
  });

  group('Stats explorer UI', () {
    Future<void> pump(WidgetTester tester, DhikrHistory h,
        {List<DhikrItem> custom = const []}) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ImameStatsExplorer(
              strings: _tr,
              accent: const Color(0xFFE4D3B3),
              history: h,
              customDhikrs: custom,
              now: tue,
            ),
          ),
        ),
      ));
    }

    testWidgets('empty state, then day/week/month with comparison',
        (tester) async {
      await pump(tester, DhikrHistory.empty);
      expect(find.byKey(const ValueKey('stats-empty')), findsOneWidget);

      var h = DhikrHistory.empty;
      h = h.record('salavat', tue, amount: 1240, titleTr: 'Salavat-ı Şerife');
      h = h.record('tevhid', tue, amount: 60);
      h = h.record('salavat', DateTime(2026, 11, 24), amount: 1000);
      await pump(tester, h);

      // Week view (default): 1.300 this week vs 1.000 last week.
      expect(find.text('1.300'), findsOneWidget);
      expect(find.text('+30% geçen haftaya göre'), findsOneWidget);
      expect(find.text('Salavat-ı Şerife'), findsOneWidget);
      expect(find.text('%95'), findsOneWidget);
      expect(find.text('30 Kas – 6 Ara'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('stats-period-day')));
      await tester.pump();
      expect(find.text('Bugün'), findsOneWidget);
      expect(find.byKey(const ValueKey('stats-bars')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('stats-period-month')));
      await tester.pump();
      expect(find.text('Aralık 2026'), findsOneWidget);
      expect(find.text('1.300'), findsOneWidget);
      // Previous month (Nov) has 1000 -> +30%.
      expect(find.text('+30% geçen aya göre'), findsOneWidget);

      // Next is disabled on the current period; previous works.
      final next = tester.widget<IconButton>(
          find.byKey(const ValueKey('stats-next')));
      expect(next.onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('stats-prev')));
      await tester.pump();
      expect(find.text('Kasım 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('stats-total')), findsOneWidget);
      expect(
          tester.widget<Text>(find.byKey(const ValueKey('stats-total'))).data,
          '1.000');
      expect(find.byKey(const ValueKey('stats-compare')), findsNothing);
    });

    testWidgets('deleted custom dhikr shows its stored title', (tester) async {
      final h = DhikrHistory.empty.record('c_9', tue,
          amount: 4, titleTr: 'Silinmiş Zikir', titleEn: 'Deleted');
      await pump(tester, h);
      expect(find.text('Silinmiş Zikir'), findsOneWidget);

      // Existing custom dhikr uses its current title.
      await pump(tester, h, custom: const [
        DhikrItem(
          id: 'c_9',
          arabic: '',
          titleTr: 'Yeni Ad',
          titleEn: 'New Name',
          meaningTr: '',
          meaningEn: '',
          targetPerRound: 33,
          isCustom: true,
        ),
      ]);
      expect(find.text('Yeni Ad'), findsOneWidget);
    });
  });
}
