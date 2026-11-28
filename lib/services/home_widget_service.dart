import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import '../models/tesbih_theme.dart';
import 'storage_service.dart';

/// Immutable snapshot of the active dhikr & daily counter rendered by the
/// native Android home screen widget.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.dhikrTitle,
    required this.dhikrArabic,
    required this.beadCount,
    required this.beadMode,
    required this.roundCount,
    required this.todayCount,
    required this.todayKey,
    required this.lifetimeCount,
    required this.languageCode,
    required this.hapticsEnabled,
    required this.accentArgb,
  });

  final String dhikrTitle;
  final String dhikrArabic;
  final int beadCount;
  final int beadMode;
  final int roundCount;
  final int todayCount;
  final String todayKey;
  final int lifetimeCount;
  final String languageCode;
  final bool hapticsEnabled;
  final int accentArgb;

  factory WidgetSnapshot.fromAppState({
    required DhikrItem dhikr,
    required int beadCount,
    required int beadMode,
    required int roundCount,
    required int lifetimeCount,
    required Map<String, int> dailyCounts,
    required AppLanguage language,
    required bool hapticsEnabled,
    required Color accentColor,
    DateTime? now,
  }) {
    final String title;
    final String arabic;
    if (dhikr.id == 'tesbihat') {
      final stage = TesbihatStage.forRound(roundCount);
      title = stage.title(language);
      arabic = stage.arabic;
    } else {
      title = dhikr.title(language);
      arabic = dhikr.arabic;
    }
    final key = StorageService.dateKey(now ?? DateTime.now());
    return WidgetSnapshot(
      dhikrTitle: title,
      dhikrArabic: arabic,
      beadCount: beadCount,
      beadMode: beadMode,
      roundCount: roundCount,
      todayCount: dailyCounts[key] ?? 0,
      todayKey: key,
      lifetimeCount: lifetimeCount,
      languageCode: language.code,
      hapticsEnabled: hapticsEnabled,
      accentArgb: accentColor.toARGB32(),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'dhikrTitle': dhikrTitle,
        'dhikrArabic': dhikrArabic,
        'beadCount': beadCount,
        'beadMode': beadMode,
        'roundCount': roundCount,
        'todayCount': todayCount,
        'todayKey': todayKey,
        'lifetimeCount': lifetimeCount,
        'languageCode': languageCode,
        'hapticsEnabled': hapticsEnabled,
        'accentArgb': accentArgb,
      };
}

/// Zero-dependency bridge between Flutter state and Android's `ImameWidgetProvider`.
class HomeWidgetService {
  static const MethodChannel channel =
      MethodChannel('com.rectus.tesbih_3d/home_widget');

  /// Pushes the latest counter & dhikr state to the home screen widget.
  Future<void> syncSnapshot(WidgetSnapshot snapshot) async {
    try {
      await channel.invokeMethod<void>('updateWidget', snapshot.toMap());
    } on MissingPluginException {
      // Unsupported platform (Web / Desktop / unit test without mock)
    } on PlatformException {
      // Non-fatal widget sync error
    }
  }

  /// Atomically retrieves and clears any `+1` taps performed directly on the widget.
  Future<int> consumePendingDelta() async {
    try {
      final delta = await channel.invokeMethod<int>('consumePendingDelta');
      if (delta == null || delta <= 0) return 0;
      return delta;
    } on MissingPluginException {
      return 0;
    } on PlatformException {
      return 0;
    }
  }
}
