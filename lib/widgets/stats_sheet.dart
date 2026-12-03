import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/tesbih_theme.dart';
import '../services/dhikr_history.dart';
import '../services/storage_service.dart';
import 'sheet_theme.dart';

/// Today / 7-day / lifetime / patina summary with a 7-day bar strip.
/// Shared by the stand-alone [StatsSheet] and the settings sheet.
class ImameStatsCard extends StatelessWidget {
  const ImameStatsCard({
    super.key,
    required this.strings,
    required this.accent,
    required this.dailyCounts,
    required this.lifetimeCount,
    required this.patinaEnabled,
  });

  final AppStrings strings;
  final Color accent;
  final Map<String, int> dailyCounts;
  final int lifetimeCount;
  final bool patinaEnabled;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final now = DateTime.now();
    final todayKey = StorageService.dateKey(now);
    final todayCount = dailyCounts[todayKey] ?? 0;
    final last7 = <int>[];
    var sevenDaySum = 0;
    for (var i = 6; i >= 0; i--) {
      final key = StorageService.dateKey(now.subtract(Duration(days: i)));
      final val = dailyCounts[key] ?? 0;
      last7.add(val);
      sevenDaySum += val;
    }
    final maxBar = math.max(1, last7.reduce(math.max));
    final patinaFrac =
        patinaEnabled ? (lifetimeCount / 500.0).clamp(0.0, 1.0) : 0.0;
    final patinaPct = (patinaFrac * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.03),
        border: Border.all(
          color: accent.withValues(alpha: 0.18),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.statsTitle,
            style: TextStyle(
              fontFamily: 'Marcellus',
              fontSize: 10,
              letterSpacing: 1.8,
              color: accent,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StatMetric(label: s.todayLabel, value: '$todayCount'),
              _StatMetric(label: s.sevenDaysLabel, value: '$sevenDaySum'),
              _StatMetric(label: s.lifetimeLabel, value: '$lifetimeCount'),
              _StatMetric(label: s.patinaLevelLabel, value: '%$patinaPct'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 26,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final frac = last7[i] / maxBar;
                final isToday = i == 6;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      height: math.max(3.0, 24.0 * frac),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: isToday
                            ? accent
                            : ImameSheetTheme.mutedInk.withValues(
                                alpha: last7[i] > 0 ? 0.55 : 0.16,
                              ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: patinaFrac,
              minHeight: 3,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }
}

/// Day / week / month explorer with a per-dhikr breakdown.
class ImameStatsExplorer extends StatefulWidget {
  const ImameStatsExplorer({
    super.key,
    required this.strings,
    required this.accent,
    required this.history,
    this.customDhikrs = const [],
    this.now,
  });

  final AppStrings strings;
  final Color accent;
  final DhikrHistory history;
  final List<DhikrItem> customDhikrs;

  /// Test hook: overrides "today".
  final DateTime? now;

  @override
  State<ImameStatsExplorer> createState() => _ImameStatsExplorerState();
}

class _ImameStatsExplorerState extends State<ImameStatsExplorer> {
  StatsPeriod _period = StatsPeriod.week;
  late DateTime _start;

  DateTime get _today => DhikrHistory.dateOnly(widget.now ?? DateTime.now());

  @override
  void initState() {
    super.initState();
    _start = DhikrHistory.periodStart(_period, _today);
  }

  void _setPeriod(StatsPeriod p) {
    setState(() {
      _period = p;
      _start = DhikrHistory.periodStart(p, _today);
    });
  }

  void _move(int delta) {
    setState(() => _start = DhikrHistory.shiftPeriod(_period, _start, delta));
  }

  bool get _isCurrent =>
      !_start.isBefore(DhikrHistory.periodStart(_period, _today));

  bool get _canGoBack {
    final oldest = DateTime(
        _today.year, _today.month, _today.day - (DhikrHistory.keepDays - 1));
    final prevEnd = DhikrHistory.periodEnd(
        _period, DhikrHistory.shiftPeriod(_period, _start, -1));
    return !prevEnd.isBefore(oldest);
  }

  String _label() {
    final s = widget.strings;
    final end = DhikrHistory.periodEnd(_period, _start);
    String dm(DateTime d) => '${d.day} ${s.monthShort[d.month - 1]}';
    switch (_period) {
      case StatsPeriod.day:
        if (_start == _today) return s.todayLabel;
        if (_start == DateTime(_today.year, _today.month, _today.day - 1)) {
          return s.yesterdayLabel;
        }
        return '${dm(_start)} ${_start.year}';
      case StatsPeriod.week:
        final yr = end.year != _today.year ? ' ${end.year}' : '';
        return '${dm(_start)} – ${dm(end)}$yr';
      case StatsPeriod.month:
        return '${s.monthNames[_start.month - 1]} ${_start.year}';
    }
  }

  String _nameOf(String id) {
    final s = widget.strings;
    if (id == DhikrHistory.legacyId) return s.legacyDhikrLabel;
    final lang = s.lang;
    for (final d in [...DhikrItem.defaults, ...widget.customDhikrs]) {
      if (d.id == id) return d.title(lang);
    }
    final stored = widget.history.titles[id];
    if (stored != null && stored.isNotEmpty) {
      return lang == AppLanguage.tr ? stored[0] : stored[1];
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final accent = widget.accent;
    final h = widget.history;
    final end = DhikrHistory.periodEnd(_period, _start);
    final totals = h.dhikrTotals(_start, end);
    final total = totals.values.fold(0, (a, b) => a + b);

    final prevStart = DhikrHistory.shiftPeriod(_period, _start, -1);
    final prevTotal =
        h.rangeTotal(prevStart, DhikrHistory.periodEnd(_period, prevStart));
    String? compare;
    var compareUp = true;
    if (prevTotal > 0) {
      final pct = ((total - prevTotal) * 100 / prevTotal).round();
      compare = s.vsPrevious(pct, _period);
      compareUp = pct >= 0;
    }

    final entries = totals.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        return c != 0 ? c : _nameOf(a.key).compareTo(_nameOf(b.key));
      });

    final todayIdx = _today.difference(_start).inDays;
    List<int>? bars;
    List<String>? labels;
    if (_period == StatsPeriod.week) {
      bars = h.dailyTotals(_start, 7);
      labels = s.weekdayShort;
    } else if (_period == StatsPeriod.month) {
      bars = h.dailyTotals(_start, end.day);
      labels = [
        for (var i = 1; i <= end.day; i++) (i == 1 || i % 5 == 0) ? '$i' : '',
      ];
    }

    const periods = [
      StatsPeriod.day,
      StatsPeriod.week,
      StatsPeriod.month,
    ];
    String periodName(StatsPeriod p) => switch (p) {
          StatsPeriod.day => s.periodDay,
          StatsPeriod.week => s.periodWeek,
          StatsPeriod.month => s.periodMonth,
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Segmented Day / Week / Month
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white.withValues(alpha: 0.04),
            border:
                Border.all(color: accent.withValues(alpha: 0.18), width: 0.8),
          ),
          child: Row(
            children: [
              for (final p in periods)
                Expanded(
                  child: GestureDetector(
                    key: ValueKey('stats-period-${p.name}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _setPeriod(p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        color: p == _period
                            ? accent.withValues(alpha: 0.18)
                            : Colors.transparent,
                      ),
                      child: Text(
                        periodName(p).toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'Marcellus',
                          fontSize: 11,
                          letterSpacing: 1.6,
                          color: p == _period
                              ? accent
                              : ImameSheetTheme.mutedInk,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // ‹ label ›
        Row(
          children: [
            IconButton(
              key: const ValueKey('stats-prev'),
              onPressed: _canGoBack ? () => _move(-1) : null,
              tooltip: s.prevPeriodTip,
              icon: const Icon(Icons.chevron_left_rounded),
              color: accent,
              disabledColor: ImameSheetTheme.mutedInk.withValues(alpha: 0.3),
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Text(
                _label(),
                key: const ValueKey('stats-label'),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 14,
                  letterSpacing: 0.8,
                  color: ImameSheetTheme.ivoryInk,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('stats-next'),
              onPressed: _isCurrent ? null : () => _move(1),
              tooltip: s.nextPeriodTip,
              icon: const Icon(Icons.chevron_right_rounded),
              color: accent,
              disabledColor: ImameSheetTheme.mutedInk.withValues(alpha: 0.3),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 4),
        // Big total + comparison
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              s.formatNumber(total),
              key: const ValueKey('stats-total'),
              style: const TextStyle(
                fontFamily: 'CormorantGaramond',
                fontSize: 40,
                height: 1.0,
                fontWeight: FontWeight.w600,
                color: ImameSheetTheme.ivoryInk,
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                s.pullsUnit,
                style: const TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 11,
                  letterSpacing: 1.0,
                  color: ImameSheetTheme.mutedInk,
                ),
              ),
            ),
          ],
        ),
        if (compare != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              compare,
              key: const ValueKey('stats-compare'),
              style: TextStyle(
                fontFamily: 'Marcellus',
                fontSize: 11,
                letterSpacing: 0.6,
                color: compareUp ? accent : ImameSheetTheme.mutedInk,
              ),
            ),
          ),
        if (bars != null && labels != null) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 92,
            width: double.infinity,
            child: CustomPaint(
              key: const ValueKey('stats-bars'),
              painter: _BarsPainter(
                values: bars,
                labels: labels,
                highlight:
                    (todayIdx >= 0 && todayIdx < bars.length) ? todayIdx : -1,
                accent: accent,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (total == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Text(
                s.statsEmpty,
                key: const ValueKey('stats-empty'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'CormorantGaramond',
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                  color: ImameSheetTheme.mutedInk,
                ),
              ),
            ),
          )
        else ...[
          Text(
            s.byDhikrLabel,
            style: TextStyle(
              fontFamily: 'Marcellus',
              fontSize: 10,
              letterSpacing: 1.8,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          for (final e in entries)
            _DhikrRow(
              name: _nameOf(e.key),
              count: s.formatNumber(e.value),
              fraction: e.value / total,
              percent: (e.value * 100 / total).round(),
              accent: accent,
            ),
        ],
      ],
    );
  }
}

class _DhikrRow extends StatelessWidget {
  const _DhikrRow({
    required this.name,
    required this.count,
    required this.fraction,
    required this.percent,
    required this.accent,
  });

  final String name;
  final String count;
  final double fraction;
  final int percent;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'CormorantGaramond',
                    fontSize: 15,
                    height: 1.15,
                    color: ImameSheetTheme.ivoryInk,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                count,
                style: const TextStyle(
                  fontFamily: 'CormorantGaramond',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: ImameSheetTheme.ivoryInk,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 34,
                child: Text(
                  '%$percent',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'Marcellus',
                    fontSize: 11,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: Colors.white.withValues(alpha: 0.07),
              valueColor: AlwaysStoppedAnimation<Color>(
                accent.withValues(alpha: 0.85),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.values,
    required this.labels,
    required this.highlight,
    required this.accent,
  });

  final List<int> values;
  final List<String> labels;
  final int highlight;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const labelH = 16.0;
    final chartH = size.height - labelH;
    final maxV = math.max(1, values.reduce(math.max));
    final slot = size.width / values.length;
    final gap = values.length > 10 ? 1.5 : 6.0;
    final barW = math.max(2.0, slot - gap);
    final paint = Paint();
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      final h = v == 0 ? 2.0 : math.max(4.0, chartH * v / maxV);
      final x = i * slot + (slot - barW) / 2;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, chartH - h, barW, h),
        const Radius.circular(2),
      );
      paint.color = i == highlight
          ? accent
          : ImameSheetTheme.mutedInk.withValues(alpha: v > 0 ? 0.55 : 0.16);
      canvas.drawRRect(r, paint);

      final label = labels[i];
      if (label.isEmpty) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: 'Marcellus',
            fontSize: 9.5,
            color: i == highlight ? accent : ImameSheetTheme.mutedInk,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x + barW / 2 - tp.width / 2, chartH + 4));
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.values != values ||
      old.highlight != highlight ||
      old.accent != accent ||
      old.labels != labels;
}

/// Stand-alone statistics bottom sheet, opened with one tap from the quick bar.
class StatsSheet extends StatelessWidget {
  const StatsSheet({
    super.key,
    required this.strings,
    required this.theme,
    required this.dailyCounts,
    required this.lifetimeCount,
    required this.patinaEnabled,
    this.history = DhikrHistory.empty,
    this.customDhikrs = const [],
  });

  final AppStrings strings;
  final TesbihTheme theme;
  final Map<String, int> dailyCounts;
  final DhikrHistory history;
  final List<DhikrItem> customDhikrs;
  final int lifetimeCount;
  final bool patinaEnabled;

  @override
  Widget build(BuildContext context) {
    final accent = ImameSheetTheme.softAccent(theme);
    return ImameSheetTheme.wrapFrostedSheet(
      accent: accent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ImameSheetTheme.grabHandle(),
              Row(
                children: [
                  Text(
                    strings.statsSheetTitle,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 12,
                      letterSpacing: 2.2,
                      color: accent,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: strings.closeLabel,
                    icon: const Icon(
                      Icons.close,
                      color: ImameSheetTheme.mutedInk,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ImameStatsExplorer(
                strings: strings,
                accent: accent,
                history: history,
                customDhikrs: customDhikrs,
              ),
              const SizedBox(height: 16),
              ImameStatsCard(
                strings: strings,
                accent: accent,
                dailyCounts: dailyCounts,
                lifetimeCount: lifetimeCount,
                patinaEnabled: patinaEnabled,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatMetric extends StatelessWidget {
  const _StatMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'CormorantGaramond',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: ImameSheetTheme.ivoryInk,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Marcellus',
            fontSize: 9.5,
            letterSpacing: 1.0,
            color: ImameSheetTheme.mutedInk,
          ),
        ),
      ],
    );
  }
}
