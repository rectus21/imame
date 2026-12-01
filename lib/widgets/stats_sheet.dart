import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/tesbih_theme.dart';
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

/// Stand-alone statistics bottom sheet, opened with one tap from the quick bar.
class StatsSheet extends StatelessWidget {
  const StatsSheet({
    super.key,
    required this.strings,
    required this.theme,
    required this.dailyCounts,
    required this.lifetimeCount,
    required this.patinaEnabled,
  });

  final AppStrings strings;
  final TesbihTheme theme;
  final Map<String, int> dailyCounts;
  final int lifetimeCount;
  final bool patinaEnabled;

  @override
  Widget build(BuildContext context) {
    final accent = ImameSheetTheme.softAccent(theme);
    return ImameSheetTheme.wrapFrostedSheet(
      accent: accent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.60,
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
