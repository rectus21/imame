import 'storage_service.dart';

/// Granularity of the statistics explorer.
enum StatsPeriod { day, week, month }

/// Per-day, per-dhikr pull history.
///
/// Shape: `dateKey ('YYYY-MM-DD') -> { dhikrId -> count }`, plus the titles
/// seen for each dhikr id so a deleted custom dhikr can still be named.
/// Instances are immutable; every mutator returns a new value.
/// Resetting the counter never touches this history.
class DhikrHistory {
  const DhikrHistory({
    this.days = const {},
    this.titles = const {},
  });

  static const DhikrHistory empty = DhikrHistory();

  /// Days of history kept.
  static const int keepDays = 400;

  /// Pseudo dhikr that holds counts from before per-dhikr tracking existed.
  static const String legacyId = '_legacy';

  final Map<String, Map<String, int>> days;

  /// dhikrId -> [titleTr, titleEn]
  final Map<String, List<String>> titles;

  bool get isEmpty => days.isEmpty;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Adds [amount] pulls of [dhikrId] on [when]'s local date.
  DhikrHistory record(
    String dhikrId,
    DateTime when, {
    int amount = 1,
    String? titleTr,
    String? titleEn,
  }) {
    if (amount <= 0) return this;
    final key = StorageService.dateKey(when);
    final newDays = _copyDays();
    final day = newDays.putIfAbsent(key, () => <String, int>{});
    day[dhikrId] = (day[dhikrId] ?? 0) + amount;
    final newTitles = Map<String, List<String>>.from(titles);
    if (titleTr != null) {
      newTitles[dhikrId] = [titleTr, titleEn ?? titleTr];
    }
    return DhikrHistory(days: newDays, titles: newTitles).pruned(now: when);
  }

  /// Takes one pull back on [when]'s date, preferring [dhikrId]; when that
  /// dhikr has nothing that day, the largest other entry of the day is used.
  DhikrHistory undo(String dhikrId, DateTime when) {
    final key = StorageService.dateKey(when);
    final day = days[key];
    if (day == null || day.isEmpty) return this;
    String? target;
    if ((day[dhikrId] ?? 0) > 0) {
      target = dhikrId;
    } else {
      var best = 0;
      day.forEach((id, n) {
        if (n > best) {
          best = n;
          target = id;
        }
      });
    }
    final t = target;
    if (t == null) return this;
    final newDays = _copyDays();
    final nd = newDays[key]!;
    final left = (nd[t] ?? 0) - 1;
    if (left > 0) {
      nd[t] = left;
    } else {
      nd.remove(t);
    }
    if (nd.isEmpty) newDays.remove(key);
    return DhikrHistory(days: newDays, titles: titles);
  }

  /// Drops days older than [keepDays] and titles no longer referenced.
  DhikrHistory pruned({DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final cutoff = StorageService.dateKey(
      DateTime(today.year, today.month, today.day - (keepDays - 1)),
    );
    final newDays = <String, Map<String, int>>{};
    final used = <String>{};
    for (final e in days.entries) {
      if (e.key.compareTo(cutoff) < 0) continue;
      final clean = <String, int>{
        for (final c in e.value.entries)
          if (c.value > 0) c.key: c.value,
      };
      if (clean.isEmpty) continue;
      newDays[e.key] = clean;
      used.addAll(clean.keys);
    }
    final newTitles = <String, List<String>>{
      for (final t in titles.entries)
        if (used.contains(t.key)) t.key: t.value,
    };
    return DhikrHistory(days: newDays, titles: newTitles);
  }

  Map<String, Map<String, int>> _copyDays() => {
        for (final e in days.entries) e.key: Map<String, int>.from(e.value),
      };

  int dayTotal(DateTime d) {
    final day = days[StorageService.dateKey(d)];
    if (day == null) return 0;
    return day.values.fold(0, (a, b) => a + b);
  }

  /// Totals per local day for [count] days beginning at [start].
  List<int> dailyTotals(DateTime start, int count) => [
        for (var i = 0; i < count; i++)
          dayTotal(DateTime(start.year, start.month, start.day + i)),
      ];

  /// Per-dhikr totals between [start] and [end], both inclusive.
  Map<String, int> dhikrTotals(DateTime start, DateTime end) {
    final out = <String, int>{};
    final from = StorageService.dateKey(start);
    final to = StorageService.dateKey(end);
    days.forEach((key, day) {
      if (key.compareTo(from) < 0 || key.compareTo(to) > 0) return;
      day.forEach((id, n) => out[id] = (out[id] ?? 0) + n);
    });
    return out;
  }

  int rangeTotal(DateTime start, DateTime end) =>
      dhikrTotals(start, end).values.fold(0, (a, b) => a + b);

  // ---- period helpers (local dates, week starts Monday) ----

  static DateTime periodStart(StatsPeriod p, DateTime d) {
    switch (p) {
      case StatsPeriod.day:
        return dateOnly(d);
      case StatsPeriod.week:
        return DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));
      case StatsPeriod.month:
        return DateTime(d.year, d.month, 1);
    }
  }

  /// Last day (inclusive) of the period that begins at [start].
  static DateTime periodEnd(StatsPeriod p, DateTime start) {
    switch (p) {
      case StatsPeriod.day:
        return dateOnly(start);
      case StatsPeriod.week:
        return DateTime(start.year, start.month, start.day + 6);
      case StatsPeriod.month:
        return DateTime(start.year, start.month + 1, 0);
    }
  }

  static DateTime shiftPeriod(StatsPeriod p, DateTime start, int delta) {
    switch (p) {
      case StatsPeriod.day:
        return DateTime(start.year, start.month, start.day + delta);
      case StatsPeriod.week:
        return DateTime(start.year, start.month, start.day + 7 * delta);
      case StatsPeriod.month:
        return DateTime(start.year, start.month + delta, 1);
    }
  }

  // ---- persistence ----

  Map<String, dynamic> toJson() {
    final p = pruned();
    return {
      'days': p.days,
      'titles': p.titles,
    };
  }

  static DhikrHistory fromJson(Object? raw) {
    if (raw is! Map) return empty;
    final newDays = <String, Map<String, int>>{};
    final rawDays = raw['days'];
    if (rawDays is Map) {
      rawDays.forEach((k, v) {
        if (k is! String || v is! Map) return;
        final day = <String, int>{};
        v.forEach((id, n) {
          if (id is String && n is num && n.toInt() > 0) day[id] = n.toInt();
        });
        if (day.isNotEmpty) newDays[k] = day;
      });
    }
    final newTitles = <String, List<String>>{};
    final rawTitles = raw['titles'];
    if (rawTitles is Map) {
      rawTitles.forEach((k, v) {
        if (k is String && v is List && v.isNotEmpty) {
          final tr = v[0].toString();
          newTitles[k] = [tr, v.length > 1 ? v[1].toString() : tr];
        }
      });
    }
    return DhikrHistory(days: newDays, titles: newTitles).pruned();
  }

  /// Seeds history from the old per-day totals (no dhikr information).
  static DhikrHistory migrateFromDaily(Map<String, int> daily) {
    final newDays = <String, Map<String, int>>{};
    daily.forEach((k, v) {
      if (v > 0) newDays[k] = {legacyId: v};
    });
    return DhikrHistory(days: newDays).pruned();
  }
}
