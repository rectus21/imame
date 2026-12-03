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

  /// Claims the `+1` taps made directly on the widget.
  ///
  /// The native side moves them from "pending" to "in flight" in one locked
  /// step and tags them with an increasing transaction id. They stay in flight
  /// (and are returned again with the same id) until [ackPendingDelta], so
  /// nothing is lost if the app dies before the taps are saved, and the id lets
  /// the caller recognise a claim it already credited.
  Future<WidgetDeltaClaim> claimPendingDelta() async {
    try {
      final raw = await channel.invokeMethod<Object?>('claimPendingDelta');
      if (raw is Map) {
        final delta = (raw['delta'] as num?)?.toInt() ?? 0;
        final txn = (raw['txn'] as num?)?.toInt() ?? 0;
        if (delta > 0 && txn > 0) return WidgetDeltaClaim(delta, txn);
      }
      return WidgetDeltaClaim.none;
    } on MissingPluginException {
      return WidgetDeltaClaim.none;
    } on PlatformException {
      return WidgetDeltaClaim.none;
    }
  }

  /// Tells the native side that claim [txn] is safely stored.
  Future<void> ackPendingDelta(int txn) async {
    try {
      await channel.invokeMethod<void>('ackPendingDelta', {'txn': txn});
    } on MissingPluginException {
      // Unsupported platform
    } on PlatformException {
      // Non-fatal: the claim is re-sent and recognised by its id.
    }
  }
}

/// Widget taps handed over by [HomeWidgetService.claimPendingDelta].
class WidgetDeltaClaim {
  const WidgetDeltaClaim(this.delta, this.txn);

  static const WidgetDeltaClaim none = WidgetDeltaClaim(0, 0);

  final int delta;
  final int txn;
}
