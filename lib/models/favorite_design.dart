import 'dart:convert';

import '../l10n/app_strings.dart';
import 'engraving_config.dart';
import 'tesbih_theme.dart';

/// The cut a theme gets when the cut option is "Tema" (auto).
BeadCutStyle resolveCutStyle(String themeId, BeadCutStyle cut) {
  if (cut != BeadCutStyle.auto) return cut;
  switch (themeId) {
    case 'oltu':
      return BeadCutStyle.fici;
    case 'malakit':
      return BeadCutStyle.kesme;
    case 'gumus':
      return BeadCutStyle.silindir;
    case 'saf_altin':
      return BeadCutStyle.uzunKesim;
    case 'kuka':
    case 'pelesenk':
      return BeadCutStyle.capsule;
    case 'visne_kehribar':
      return BeadCutStyle.badem;
    case 'yesim':
    case 'lapis':
    case 'akik':
    case 'firuze':
    case 'kaplan_gozu':
    case 'sedef':
      return BeadCutStyle.sphere;
    default:
      return BeadCutStyle.arpa;
  }
}

enum FavoriteAddResult { added, duplicate, full }

/// A saved Atölye look: everything the studio controls, applied in one tap.
class FavoriteDesign {
  const FavoriteDesign({
    required this.id,
    required this.name,
    required this.themeId,
    required this.beadMode,
    required this.cut,
    required this.beadSize,
    required this.cordColor,
    required this.inlay,
    required this.imameShape,
    required this.metal,
    required this.tasselStyle,
    required this.tasselTip,
    required this.backdrop,
    required this.atmosphere,
  });

  final String id;
  final String name;
  final String themeId;
  final int beadMode;
  final BeadCutStyle cut;
  final BeadSizeOption beadSize;
  final CordColorOption cordColor;
  final bool inlay;
  final ImameShape imameShape;
  final EngravingMetal metal;
  final TasselStyle tasselStyle;
  final TasselTip tasselTip;
  final StudioBackdrop backdrop;
  final StudioAtmosphere atmosphere;

  FavoriteDesign copyWith({String? name}) => FavoriteDesign(
        id: id,
        name: name ?? this.name,
        themeId: themeId,
        beadMode: beadMode,
        cut: cut,
        beadSize: beadSize,
        cordColor: cordColor,
        inlay: inlay,
        imameShape: imameShape,
        metal: metal,
        tasselStyle: tasselStyle,
        tasselTip: tasselTip,
        backdrop: backdrop,
        atmosphere: atmosphere,
      );

  /// Identity of the look itself (ignores id and name) for duplicate checks.
  String get signature => [
        themeId,
        beadMode,
        cut.id,
        beadSize.id,
        cordColor.id,
        inlay,
        imameShape.id,
        metal.id,
        tasselStyle.id,
        tasselTip.id,
        backdrop.id,
        atmosphere.id,
      ].join('|');

  bool sameLook(FavoriteDesign other) => signature == other.signature;

  /// "Oltu · Arpa" style default name.
  static String defaultName(
    String themeId,
    BeadCutStyle cut,
    AppLanguage lang,
  ) {
    final theme = TesbihTheme.byId(themeId);
    return '${theme.name(lang)} · ${resolveCutStyle(themeId, cut).label(lang)}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'themeId': themeId,
        'beadMode': beadMode,
        'cut': cut.id,
        'beadSize': beadSize.id,
        'cordColor': cordColor.id,
        'inlay': inlay,
        'imameShape': imameShape.id,
        'metal': metal.id,
        'tasselStyle': tasselStyle.id,
        'tasselTip': tasselTip.id,
        'backdrop': backdrop.id,
        'atmosphere': atmosphere.id,
      };

  static FavoriteDesign? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final themeId = raw['themeId'];
    if (id is! String || id.isEmpty || themeId is! String) return null;
    final name = raw['name'];
    final mode = raw['beadMode'];
    return FavoriteDesign(
      id: id,
      name: name is String && name.trim().isNotEmpty
          ? name.trim()
          : TesbihTheme.byId(themeId).name(AppLanguage.tr),
      themeId: TesbihTheme.byId(themeId).id,
      beadMode: mode is num && mode.toInt() == 99 ? 99 : 33,
      cut: BeadCutStyle.fromId(raw['cut'] as String?),
      beadSize: BeadSizeOption.fromId(raw['beadSize'] as String?),
      cordColor: CordColorOption.fromId(raw['cordColor'] as String?),
      inlay: raw['inlay'] is bool ? raw['inlay'] as bool : false,
      imameShape: ImameShape.fromId(raw['imameShape'] as String?),
      metal: EngravingMetal.fromId(raw['metal'] as String?),
      tasselStyle: TasselStyle.fromId(raw['tasselStyle'] as String?),
      tasselTip: TasselTip.fromId(raw['tasselTip'] as String?),
      backdrop: StudioBackdrop.fromId(raw['backdrop'] as String?),
      atmosphere: StudioAtmosphere.fromId(raw['atmosphere'] as String?),
    );
  }

  static List<FavoriteDesign> listFromJson(Object? raw) {
    if (raw is! List) return const [];
    final out = <FavoriteDesign>[];
    for (final item in raw) {
      final f = tryFromJson(item);
      if (f == null) continue;
      if (out.any((e) => e.id == f.id || e.sameLook(f))) continue;
      out.add(f);
      if (out.length >= FavoriteDesigns.maxCount) break;
    }
    return out;
  }

  static String encodeList(List<FavoriteDesign> list) =>
      json.encode(list.map((e) => e.toJson()).toList());

  static List<FavoriteDesign> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      return listFromJson(json.decode(raw));
    } catch (_) {
      return const [];
    }
  }
}

/// Pure list operations for the favorites row (kept out of widgets for tests).
abstract final class FavoriteDesigns {
  static const int maxCount = 24;
  static const int maxNameLength = 24;

  /// Trims, caps the length and falls back to [fallback] when empty.
  static String cleanName(String raw, String fallback) {
    final t = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty) return fallback;
    return t.length > maxNameLength ? t.substring(0, maxNameLength).trim() : t;
  }

  static List<FavoriteDesign> rename(
    List<FavoriteDesign> list,
    String id,
    String name,
  ) =>
      [
        for (final e in list)
          if (e.id == id) e.copyWith(name: cleanName(name, e.name)) else e,
      ];

  static (List<FavoriteDesign>, FavoriteAddResult) add(
    List<FavoriteDesign> list,
    FavoriteDesign fav,
  ) {
    if (list.any((e) => e.sameLook(fav))) {
      return (list, FavoriteAddResult.duplicate);
    }
    if (list.length >= maxCount) return (list, FavoriteAddResult.full);
    return ([...list, fav], FavoriteAddResult.added);
  }

  static List<FavoriteDesign> remove(List<FavoriteDesign> list, String id) =>
      [for (final e in list) if (e.id != id) e];
}
