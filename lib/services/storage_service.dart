import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/engraving_config.dart';
import '../models/favorite_design.dart';
import '../models/tesbih_theme.dart';
import 'dhikr_history.dart';

class TesbihSavedState {
  const TesbihSavedState({
    required this.themeId,
    required this.dhikrId,
    required this.beadMode,
    required this.beadCount,
    required this.roundCount,
    required this.lifetimeCount,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.tapToCountEnabled,
    required this.patinaEnabled,
    required this.tasselStyle,
    required this.tasselTip,
    required this.language,
    required this.engraving,
    required this.customDhikrs,
    required this.atmosphere,
    required this.backdrop,
    required this.cordColor,
    required this.cutStyle,
    this.beadSize = BeadSizeOption.medium,
    required this.inlayEnabled,
    required this.zenModeEnabled,
    required this.tiltLightEnabled,
    required this.volumeKeyCountEnabled,
    required this.dailyCounts,
    this.history = DhikrHistory.empty,
    this.favorites = const [],
  });

  final String themeId;
  final String dhikrId;
  final int beadMode;
  final int beadCount;
  final int roundCount;
  final int lifetimeCount;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool tapToCountEnabled;
  final bool patinaEnabled;
  final TasselStyle tasselStyle;
  final TasselTip tasselTip;
  final AppLanguage language;
  final EngravingConfig engraving;
  final List<DhikrItem> customDhikrs;
  final StudioAtmosphere atmosphere;
  final StudioBackdrop backdrop;
  final CordColorOption cordColor;
  final BeadCutStyle cutStyle;
  final BeadSizeOption beadSize;
  final bool inlayEnabled;
  final bool zenModeEnabled;
  final bool tiltLightEnabled;
  final bool volumeKeyCountEnabled;
  final Map<String, int> dailyCounts;
  final DhikrHistory history;
  final List<FavoriteDesign> favorites;

  Map<String, dynamic> toBackupJson({DateTime? exportedAt}) => {
        'schemaVersion': 1,
        'app': 'imame',
        'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
        'themeId': themeId,
        'dhikrId': dhikrId,
        'beadMode': beadMode,
        'beadCount': beadCount,
        'roundCount': roundCount,
        'lifetimeCount': lifetimeCount,
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
        'tapToCountEnabled': tapToCountEnabled,
        'patinaEnabled': patinaEnabled,
        'tasselStyle': tasselStyle.id,
        'tasselTip': tasselTip.id,
        'language': language.code,
        'engraving': engraving.toMap(),
        'customDhikrs': customDhikrs.map((e) => e.toJson()).toList(),
        'atmosphere': atmosphere.id,
        'backdrop': backdrop.id,
        'cordColor': cordColor.id,
        'cutStyle': cutStyle.id,
        'beadSize': beadSize.id,
        'inlayEnabled': inlayEnabled,
        'zenModeEnabled': zenModeEnabled,
        'tiltLightEnabled': tiltLightEnabled,
        'volumeKeyCountEnabled': volumeKeyCountEnabled,
        'dailyCounts': StorageService.pruneDailyCounts(dailyCounts),
        'dhikrHistory': history.toJson(),
        'favorites': favorites.map((e) => e.toJson()).toList(),
      };

  static TesbihSavedState fromBackupJson(Map<String, dynamic> map) {
    final appTag = map['app'];
    if (appTag != null && appTag != 'imame') {
      throw const FormatException('Not a TesbihEl backup');
    }
    if (!map.containsKey('beadCount') &&
        !map.containsKey('lifetimeCount') &&
        !map.containsKey('themeId') &&
        !map.containsKey('dhikrId')) {
      throw const FormatException('Missing backup fields');
    }

    int readInt(String key, int fallback) {
      final v = map[key];
      return v is num ? v.toInt() : fallback;
    }

    bool readBool(String key, bool fallback) {
      final v = map[key];
      return v is bool ? v : fallback;
    }

    final mode = readInt('beadMode', 33) == 99 ? 99 : 33;
    final count = readInt('beadCount', 0).clamp(0, mode - 1);
    final round = readInt('roundCount', 0) < 0 ? 0 : readInt('roundCount', 0);
    final lifetime =
        readInt('lifetimeCount', 0) < 0 ? 0 : readInt('lifetimeCount', 0);

    final engRaw = map['engraving'];
    final engraving = engRaw is Map
        ? EngravingConfig.fromMap({
            for (final e in engRaw.entries)
              e.key.toString(): e.value?.toString(),
          })
        : EngravingConfig.initial;

    final customList = <DhikrItem>[];
    final customRaw = map['customDhikrs'];
    if (customRaw is List) {
      for (final item in customRaw) {
        if (item is Map<String, dynamic>) {
          customList.add(DhikrItem.fromJson(item));
        }
      }
    }

    final dailyMap = <String, int>{};
    final dailyRaw = map['dailyCounts'];
    if (dailyRaw is Map) {
      dailyRaw.forEach((k, v) {
        if (k is String && v is num && v.toInt() > 0) {
          dailyMap[k] = v.toInt();
        }
      });
    }

    final prunedDaily = StorageService.pruneDailyCounts(dailyMap);
    // Old backups have no dhikrHistory: seed it from the per-day totals.
    final history = map['dhikrHistory'] is Map
        ? DhikrHistory.fromJson(map['dhikrHistory'])
        : DhikrHistory.migrateFromDaily(prunedDaily);

    return TesbihSavedState(
      themeId: TesbihTheme.byId(map['themeId'] as String?).id,
      dhikrId: (map['dhikrId'] as String?) ?? 'tesbihat',
      beadMode: mode,
      beadCount: count,
      roundCount: round,
      lifetimeCount: lifetime,
      soundEnabled: readBool('soundEnabled', true),
      hapticsEnabled: readBool('hapticsEnabled', true),
      tapToCountEnabled: readBool('tapToCountEnabled', true),
      patinaEnabled: readBool('patinaEnabled', true),
      tasselStyle: TasselStyle.fromId(map['tasselStyle'] as String?),
      tasselTip: TasselTip.fromId(map['tasselTip'] as String?),
      language: AppLanguage.fromCode(map['language'] as String?),
      engraving: engraving,
      customDhikrs: customList,
      atmosphere: StudioAtmosphere.fromId(map['atmosphere'] as String?),
      backdrop: StudioBackdrop.fromId(map['backdrop'] as String?),
      cordColor: CordColorOption.fromId(map['cordColor'] as String?),
      cutStyle: BeadCutStyle.fromId(map['cutStyle'] as String?),
      beadSize: BeadSizeOption.fromId(map['beadSize'] as String?),
      inlayEnabled: readBool('inlayEnabled', false),
      zenModeEnabled: readBool('zenModeEnabled', true),
      tiltLightEnabled: readBool('tiltLightEnabled', true),
      volumeKeyCountEnabled: readBool('volumeKeyCountEnabled', true),
      dailyCounts: prunedDaily,
      history: history,
      // Old backups have no favorites key.
      favorites: FavoriteDesign.listFromJson(map['favorites']),
    );
  }
}

class StorageService {
  static const _kThemeId = 'imame_theme_id';
  static const _kDhikrId = 'imame_dhikr_id';
  static const _kBeadMode = 'imame_bead_mode';
  static const _kBeadCount = 'imame_bead_count';
  static const _kRoundCount = 'imame_round_count';
  static const _kLifetimeCount = 'imame_lifetime_count';
  static const _kSound = 'imame_sound';
  static const _kHaptics = 'imame_haptics';
  static const _kTapToCount = 'imame_tap_to_count';
  static const _kPatina = 'imame_patina_enabled';
  static const _kTasselStyle = 'imame_tassel_style';
  static const _kTasselTip = 'imame_tassel_tip';
  static const _kLanguage = 'imame_language';
  static const _kEngText = 'imame_eng_text';
  static const _kEngScript = 'imame_eng_script';
  static const _kEngMetal = 'imame_eng_metal';
  static const _kEngCraft = 'imame_eng_craft';
  static const _kEngLayout = 'imame_eng_layout';
  static const _kEngShape = 'imame_eng_shape';
  static const _kCustomDhikrs = 'imame_custom_dhikrs';
  static const _kAtmosphere = 'imame_atmosphere';
  static const _kBackdrop = 'imame_backdrop';
  static const _kCordColor = 'imame_cord_color';
  static const _kCutStyle = 'imame_cut_style';
  static const _kBeadSize = 'imame_bead_size';
  static const _kInlay = 'imame_inlay_enabled';
  static const _kZenMode = 'imame_zen_mode';
  static const _kTiltLight = 'imame_tilt_light';
  static const _kVolumeKey = 'imame_volume_key';
  static const _kDailyCounts = 'imame_daily_counts';
  static const _kDhikrHistory = 'imame_dhikr_history';
  static const _kFavorites = 'imame_favorites';
  static const _kWidgetTxn = 'imame_widget_txn';

  static String dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Map<String, int> pruneDailyCounts(
    Map<String, int> input, {
    DateTime? now,
    int keepDays = 14,
  }) {
    final today = now ?? DateTime.now();
    final cutoff = dateKey(today.subtract(Duration(days: keepDays - 1)));
    final out = <String, int>{};
    final keys = input.keys.where((k) => k.compareTo(cutoff) >= 0).toList()
      ..sort();
    for (final k in keys) {
      final v = input[k] ?? 0;
      if (v > 0) out[k] = v;
    }
    return out;
  }

  Future<TesbihSavedState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final customRaw = prefs.getString(_kCustomDhikrs);
    final customList = <DhikrItem>[];
    if (customRaw != null && customRaw.isNotEmpty) {
      try {
        final decoded = json.decode(customRaw) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            customList.add(DhikrItem.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final dailyRaw = prefs.getString(_kDailyCounts);
    final dailyMap = <String, int>{};
    if (dailyRaw != null && dailyRaw.isNotEmpty) {
      try {
        final decoded = json.decode(dailyRaw) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is num && v.toInt() > 0) dailyMap[k] = v.toInt();
        });
      } catch (_) {}
    }

    final prunedDaily = pruneDailyCounts(dailyMap);
    final historyRaw = prefs.getString(_kDhikrHistory);
    DhikrHistory? history;
    if (historyRaw != null && historyRaw.isNotEmpty) {
      try {
        history = DhikrHistory.fromJson(json.decode(historyRaw));
      } catch (_) {}
    }
    // First launch after the upgrade: seed from the old 14-day totals.
    history ??= DhikrHistory.migrateFromDaily(prunedDaily);

    return TesbihSavedState(
      themeId: prefs.getString(_kThemeId) ?? 'oltu',
      dhikrId: prefs.getString(_kDhikrId) ?? 'tesbihat',
      beadMode: (prefs.getInt(_kBeadMode) ?? 33) == 99 ? 99 : 33,
      beadCount: prefs.getInt(_kBeadCount) ?? 0,
      roundCount: prefs.getInt(_kRoundCount) ?? 0,
      lifetimeCount: prefs.getInt(_kLifetimeCount) ?? 0,
      soundEnabled: prefs.getBool(_kSound) ?? true,
      hapticsEnabled: prefs.getBool(_kHaptics) ?? true,
      tapToCountEnabled: prefs.getBool(_kTapToCount) ?? true,
      patinaEnabled: prefs.getBool(_kPatina) ?? true,
      tasselStyle: TasselStyle.fromId(prefs.getString(_kTasselStyle)),
      tasselTip: TasselTip.fromId(prefs.getString(_kTasselTip)),
      language: AppLanguage.fromCode(prefs.getString(_kLanguage)),
      engraving: EngravingConfig.fromMap({
        'text': prefs.getString(_kEngText),
        'scriptStyle': prefs.getString(_kEngScript),
        'metal': prefs.getString(_kEngMetal),
        'craftMode': prefs.getString(_kEngCraft),
        'layout': prefs.getString(_kEngLayout),
        'shape': prefs.getString(_kEngShape),
      }),
      customDhikrs: customList,
      atmosphere: StudioAtmosphere.fromId(prefs.getString(_kAtmosphere)),
      backdrop: StudioBackdrop.fromId(prefs.getString(_kBackdrop)),
      cordColor: CordColorOption.fromId(prefs.getString(_kCordColor)),
      cutStyle: BeadCutStyle.fromId(prefs.getString(_kCutStyle)),
      beadSize: BeadSizeOption.fromId(prefs.getString(_kBeadSize)),
      inlayEnabled: prefs.getBool(_kInlay) ?? false,
      zenModeEnabled: prefs.getBool(_kZenMode) ?? true,
      tiltLightEnabled: prefs.getBool(_kTiltLight) ?? true,
      volumeKeyCountEnabled: prefs.getBool(_kVolumeKey) ?? true,
      dailyCounts: prunedDaily,
      history: history,
      favorites: FavoriteDesign.decodeList(prefs.getString(_kFavorites)),
    );
  }

  Future<void> saveFavorites(List<FavoriteDesign> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kFavorites, FavoriteDesign.encodeList(favorites));
  }

  Future<void> saveCounts(
      int beadCount, int roundCount, int lifetimeCount) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBeadCount, beadCount);
    await prefs.setInt(_kRoundCount, roundCount);
    await prefs.setInt(_kLifetimeCount, lifetimeCount);
  }

  Future<void> saveDailyCounts(Map<String, int> dailyCounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kDailyCounts,
      json.encode(pruneDailyCounts(dailyCounts)),
    );
  }

  /// Persists one immutable counter snapshot using a single preferences
  /// instance. Callers should serialize invocations when rapid updates are
  /// possible so an older snapshot can never finish after a newer one.
  Future<void> saveCounterSnapshot({
    required int beadCount,
    required int roundCount,
    required int lifetimeCount,
    required Map<String, int> dailyCounts,
    DhikrHistory? history,
    int? widgetTxn,
  }) async {
    final encodedDaily = json.encode(
      pruneDailyCounts(Map<String, int>.from(dailyCounts)),
    );
    final encodedHistory =
        history == null ? null : json.encode(history.toJson());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBeadCount, beadCount);
    await prefs.setInt(_kRoundCount, roundCount);
    await prefs.setInt(_kLifetimeCount, lifetimeCount);
    await prefs.setString(_kDailyCounts, encodedDaily);
    if (encodedHistory != null) {
      await prefs.setString(_kDhikrHistory, encodedHistory);
    }
    if (widgetTxn != null) await prefs.setInt(_kWidgetTxn, widgetTxn);
  }

  /// Id of the last home-screen-widget claim already credited to the counters.
  Future<int> loadLastWidgetTxn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kWidgetTxn) ?? 0;
  }

  Future<void> saveHistory(DhikrHistory history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDhikrHistory, json.encode(history.toJson()));
  }

  Future<void> saveBeadMode(int mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBeadMode, mode);
  }

  Future<void> saveTheme(String themeId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeId, themeId);
  }

  Future<void> saveCraftVisuals({
    required StudioAtmosphere atmosphere,
    StudioBackdrop? backdrop,
    CordColorOption? cordColor,
    required BeadCutStyle cutStyle,
    BeadSizeOption? beadSize,
    required bool inlayEnabled,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAtmosphere, atmosphere.id);
    if (backdrop != null) {
      await prefs.setString(_kBackdrop, backdrop.id);
    }
    if (cordColor != null) {
      await prefs.setString(_kCordColor, cordColor.id);
    }
    await prefs.setString(_kCutStyle, cutStyle.id);
    if (beadSize != null) {
      await prefs.setString(_kBeadSize, beadSize.id);
    }
    await prefs.setBool(_kInlay, inlayEnabled);
  }

  Future<void> saveTassel(TasselStyle style, TasselTip tip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTasselStyle, style.id);
    await prefs.setString(_kTasselTip, tip.id);
  }

  Future<void> saveDhikr(String dhikrId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDhikrId, dhikrId);
  }

  Future<void> saveCustomDhikrs(List<DhikrItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCustomDhikrs,
      json.encode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> savePreferences({
    required bool soundEnabled,
    required bool hapticsEnabled,
    required bool tapToCountEnabled,
    required bool patinaEnabled,
    required AppLanguage language,
    bool? zenModeEnabled,
    bool? tiltLightEnabled,
    bool? volumeKeyCountEnabled,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSound, soundEnabled);
    await prefs.setBool(_kHaptics, hapticsEnabled);
    await prefs.setBool(_kTapToCount, tapToCountEnabled);
    await prefs.setBool(_kPatina, patinaEnabled);
    await prefs.setString(_kLanguage, language.code);
    if (zenModeEnabled != null) {
      await prefs.setBool(_kZenMode, zenModeEnabled);
    }
    if (tiltLightEnabled != null) {
      await prefs.setBool(_kTiltLight, tiltLightEnabled);
    }
    if (volumeKeyCountEnabled != null) {
      await prefs.setBool(_kVolumeKey, volumeKeyCountEnabled);
    }
  }

  Future<void> saveEngraving(EngravingConfig cfg) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEngText, cfg.text);
    await prefs.setString(_kEngScript, cfg.scriptStyle.id);
    await prefs.setString(_kEngMetal, cfg.metal.id);
    await prefs.setString(_kEngCraft, cfg.craftMode.id);
    await prefs.setString(_kEngLayout, cfg.layout.id);
    await prefs.setString(_kEngShape, cfg.shape.id);
  }

  static TesbihSavedState parseBackupJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty backup JSON');
    }
    final decoded = json.decode(trimmed);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object');
    }
    return TesbihSavedState.fromBackupJson(decoded);
  }

  Future<void> saveAll(TesbihSavedState state) async {
    await saveCounts(state.beadCount, state.roundCount, state.lifetimeCount);
    await saveDailyCounts(state.dailyCounts);
    await saveHistory(state.history);
    await saveBeadMode(state.beadMode);
    await saveTheme(state.themeId);
    await saveCraftVisuals(
      atmosphere: state.atmosphere,
      backdrop: state.backdrop,
      cordColor: state.cordColor,
      cutStyle: state.cutStyle,
      beadSize: state.beadSize,
      inlayEnabled: state.inlayEnabled,
    );
    await saveTassel(state.tasselStyle, state.tasselTip);
    await saveDhikr(state.dhikrId);
    await saveCustomDhikrs(state.customDhikrs);
    await savePreferences(
      soundEnabled: state.soundEnabled,
      hapticsEnabled: state.hapticsEnabled,
      tapToCountEnabled: state.tapToCountEnabled,
      patinaEnabled: state.patinaEnabled,
      language: state.language,
      zenModeEnabled: state.zenModeEnabled,
      tiltLightEnabled: state.tiltLightEnabled,
      volumeKeyCountEnabled: state.volumeKeyCountEnabled,
    );
    await saveEngraving(state.engraving);
    await saveFavorites(state.favorites);
  }

  Future<String> exportBackupJson() async {
    final current = await load();
    return const JsonEncoder.withIndent('  ').convert(current.toBackupJson());
  }

  Future<TesbihSavedState> importBackupJson(String rawJson) async {
    final parsed = parseBackupJson(rawJson);
    await saveAll(parsed);
    return parsed;
  }
}
