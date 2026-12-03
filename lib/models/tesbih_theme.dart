import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import 'engraving_config.dart';

enum StudioAtmosphere {
  museum(
    id: 'museum',
    labelTr: 'Müze Spotu',
    labelEn: 'Museum Spot',
    lightColor: [1.00, 0.98, 0.96],
    bgTint: [0.036, 0.032, 0.028],
  ),
  candle(
    id: 'candle',
    labelTr: 'Sıcak Kandil',
    labelEn: 'Warm Candle',
    lightColor: [1.00, 0.78, 0.44],
    bgTint: [0.062, 0.034, 0.014],
  ),
  daylight(
    id: 'daylight',
    labelTr: 'Gün Işığı',
    labelEn: 'Soft Daylight',
    lightColor: [0.92, 0.96, 1.00],
    bgTint: [0.030, 0.036, 0.044],
  );

  const StudioAtmosphere({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.lightColor,
    required this.bgTint,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final List<double> lightColor;
  final List<double> bgTint;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static StudioAtmosphere fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => museum);
}

enum StudioBackdrop {
  velvet(
    id: 'velvet',
    labelTr: 'Siyah Kadife',
    labelEn: 'Obsidian Velvet',
    swatchColor: Color(0xFF1A1B22),
    shaderIndex: 0.0,
  ),
  oled(
    id: 'oled',
    labelTr: 'Saf OLED',
    labelEn: 'Pure OLED',
    swatchColor: Color(0xFF040404),
    shaderIndex: 1.0,
  ),
  goldenSmoke(
    id: 'altin_duman',
    labelTr: 'Altın Duman',
    labelEn: 'Golden Smoke',
    swatchColor: Color(0xFF1A0E03),
    shaderIndex: 12.0,
  ),
  lanternGlow(
    id: 'kandil_bokeh',
    labelTr: 'Kandil Işığı',
    labelEn: 'Lantern Glow',
    swatchColor: Color(0xFF291404),
    shaderIndex: 13.0,
  ),
  woodenArch(
    id: 'ahsap_kemer',
    labelTr: 'Ahşap Kemer',
    labelEn: 'Wooden Arch',
    swatchColor: Color(0xFF431E08),
    shaderIndex: 14.0,
  ),
  walnut(
    id: 'walnut',
    labelTr: 'Ceviz Masa',
    labelEn: 'Walnut Desk',
    swatchColor: Color(0xFF271308),
    shaderIndex: 10.0,
  ),
  marble(
    id: 'marble',
    labelTr: 'Koyu Mermer',
    labelEn: 'Dark Marble',
    swatchColor: Color(0xFF191816),
    shaderIndex: 11.0,
  ),
  slate(
    id: 'arduvaz',
    labelTr: 'Arduvaz Taş',
    labelEn: 'Slate',
    swatchColor: Color(0xFF222324),
    shaderIndex: 15.0,
  ),
  cini(
    id: 'cini',
    labelTr: 'İznik Çini',
    labelEn: 'Iznik Tile',
    swatchColor: Color(0xFF144B6E),
    shaderIndex: 4.0,
  ),
  emerald(
    id: 'emerald',
    labelTr: 'Zümrüt Kadife',
    labelEn: 'Emerald Velvet',
    swatchColor: Color(0xFF0E3826),
    shaderIndex: 5.0,
  ),
  navyMarble(
    id: 'lacivert_mermer',
    labelTr: 'Lacivert Mermer',
    labelEn: 'Navy Gold Marble',
    swatchColor: Color(0xFF14254A),
    shaderIndex: 6.0,
  ),
  burgundyVelvet(
    id: 'bordo_kadife',
    labelTr: 'Bordo Kadife',
    labelEn: 'Burgundy Velvet',
    swatchColor: Color(0xFF4A0C18),
    shaderIndex: 7.0,
  ),
  turquoiseCini(
    id: 'turkuaz_cini',
    labelTr: 'Turkuaz Çini',
    labelEn: 'Turquoise Tile',
    swatchColor: Color(0xFF1A8C98),
    shaderIndex: 8.0,
  ),
  fajrSky(
    id: 'fecir_gokyuzu',
    labelTr: 'Fecir Gökyüzü',
    labelEn: 'Dawn Sky',
    swatchColor: Color(0xFF8C3B5E),
    shaderIndex: 9.0,
  ),
  istanbulNight(
    id: 'istanbul_gece',
    labelTr: 'İstanbul Gecesi',
    labelEn: 'Istanbul Night',
    swatchColor: Color(0xFF110F12),
    shaderIndex: 16.0,
  ),
  cognacLeather(
    id: 'deri',
    labelTr: 'Konyak Deri',
    labelEn: 'Cognac Leather',
    swatchColor: Color(0xFF330F04),
    shaderIndex: 17.0,
  );

  const StudioBackdrop({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.swatchColor,
    required this.shaderIndex,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final Color swatchColor;
  final double shaderIndex;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static StudioBackdrop fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => velvet);
}

enum CordColorOption {
  auto(
    id: 'auto',
    labelTr: 'Otomatik',
    labelEn: 'Auto',
    swatchColor: Color(0xFF9EA4B0),
    rgb: null,
  ),
  obsidianSilk(
    id: 'obsidian_silk',
    labelTr: 'Siyah İpek',
    labelEn: 'Black Silk',
    swatchColor: Color(0xFF202228),
    rgb: [0.16, 0.17, 0.20],
  ),
  goldBraid(
    id: 'gold_braid',
    labelTr: 'Altın Sırma',
    labelEn: 'Gold Braid',
    swatchColor: Color(0xFFD5A644),
    rgb: [0.58, 0.44, 0.17],
  ),
  silverBraid(
    id: 'silver_braid',
    labelTr: 'Gümüş Sırma',
    labelEn: 'Silver Braid',
    swatchColor: Color(0xFFBCC4D0),
    rgb: [0.48, 0.51, 0.56],
  ),
  burgundySilk(
    id: 'burgundy_silk',
    labelTr: 'Bordo İpek',
    labelEn: 'Burgundy Silk',
    swatchColor: Color(0xFF7E1D24),
    rgb: [0.46, 0.10, 0.13],
  ),
  emeraldSilk(
    id: 'emerald_silk',
    labelTr: 'Zümrüt İpek',
    labelEn: 'Emerald Silk',
    swatchColor: Color(0xFF146444),
    rgb: [0.09, 0.38, 0.24],
  ),
  navySilk(
    id: 'navy_silk',
    labelTr: 'Lacivert İpek',
    labelEn: 'Navy Silk',
    swatchColor: Color(0xFF1A3A7A),
    rgb: [0.12, 0.24, 0.48],
  ),
  ivorySilk(
    id: 'ivory_silk',
    labelTr: 'Fildişi İpek',
    labelEn: 'Ivory Silk',
    swatchColor: Color(0xFFE6DCC8),
    rgb: [0.76, 0.71, 0.62],
  );

  const CordColorOption({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.swatchColor,
    required this.rgb,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final Color swatchColor;
  final List<double>? rgb;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static CordColorOption fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => auto);
}

enum BeadCutStyle {
  auto(id: 'auto', labelTr: 'Tema', labelEn: 'Theme'),
  arpa(id: 'arpa', labelTr: 'Arpa', labelEn: 'Barley'),
  sphere(id: 'sphere', labelTr: 'Küre', labelEn: 'Sphere'),
  fici(id: 'fici', labelTr: 'Fıçı', labelEn: 'Barrel'),
  capsule(id: 'capsule', labelTr: 'Kapsül', labelEn: 'Capsule'),
  badem(id: 'badem', labelTr: 'Uzun Badem', labelEn: 'Long Almond'),
  beyzi(id: 'beyzi', labelTr: 'Beyzi', labelEn: 'Ovoid'),
  silindir(id: 'silindir', labelTr: 'Silindir', labelEn: 'Cylinder'),
  kesme(id: 'kesme', labelTr: 'Kesme', labelEn: 'Faceted Cut'),
  uzunKesim(id: 'uzun_kesim', labelTr: 'Uzun Kesim', labelEn: 'Long Cylinder');

  const BeadCutStyle({
    required this.id,
    required this.labelTr,
    required this.labelEn,
  });

  final String id;
  final String labelTr;
  final String labelEn;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static BeadCutStyle fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => auto);
}

enum BeadSizeOption {
  small(id: 'small', labelTr: 'İnce', labelEn: 'Small', scale: 0.88),
  medium(id: 'medium', labelTr: 'Klasik', labelEn: 'Classic', scale: 1.00),
  large(id: 'large', labelTr: 'İri', labelEn: 'Large', scale: 1.12);

  const BeadSizeOption({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.scale,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final double scale;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static BeadSizeOption fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => medium);
}

class TesbihatStage {
  const TesbihatStage({
    required this.stageIndex,
    required this.arabic,
    required this.titleTr,
    required this.titleEn,
  });

  final int stageIndex;
  final String arabic;
  final String titleTr;
  final String titleEn;

  int get stageNumber => stageIndex + 1;
  String title(AppLanguage lang) => lang == AppLanguage.tr ? titleTr : titleEn;

  static const List<TesbihatStage> stages = [
    TesbihatStage(
      stageIndex: 0,
      arabic: 'سُبْحَانَ اللَّهِ',
      titleTr: 'Sübhanallah',
      titleEn: 'SubhanAllah',
    ),
    TesbihatStage(
      stageIndex: 1,
      arabic: 'الْحَمْدُ لِلَّهِ',
      titleTr: 'Elhamdülillah',
      titleEn: 'Alhamdulillah',
    ),
    TesbihatStage(
      stageIndex: 2,
      arabic: 'اللَّهُ أَكْبَرُ',
      titleTr: 'Allahu Ekber',
      titleEn: 'Allahu Akbar',
    ),
  ];

  static TesbihatStage forRound(int round) => stages[round.abs() % 3];
}

enum TasselStyle {
  silverKazaz(
    id: 'silver_kazaz',
    labelTr: '925 Gümüş Kazaz',
    labelEn: '925 Silver Kazaz',
    swatchColor: Color(0xFFDCE2EC),
  ),
  goldSystem(
    id: 'gold_system',
    labelTr: '24K Altın Sistem',
    labelEn: '24K Gold System',
    swatchColor: Color(0xFFEBC05E),
  ),
  silk(
    id: 'silk',
    labelTr: 'İpek Püskül',
    labelEn: 'Silk Tassel',
    swatchColor: Color(0xFF7C272B),
  ),
  engravedMetal(
    id: 'engraved_metal',
    labelTr: 'İşlemeli Metal',
    labelEn: 'Engraved Metal',
    swatchColor: Color(0xFFC9B48B),
  ),
  sirma(
    id: 'sirma',
    labelTr: 'Sırma Püskül',
    labelEn: 'Gold Thread',
    swatchColor: Color(0xFFD9A93C),
  ),
  ipekKamci(
    id: 'ipek_kamci',
    labelTr: 'İpek Kamçı',
    labelEn: 'Silk Whip',
    swatchColor: Color(0xFF8E2E36),
  ),
  boncuklu(
    id: 'boncuklu',
    labelTr: 'Boncuklu Püskül',
    labelEn: 'Beaded Tassel',
    swatchColor: Color(0xFF3F6E8C),
  );

  const TasselStyle({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.swatchColor,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final Color swatchColor;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static TasselStyle fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => silverKazaz);
}

enum TasselTip {
  drop(id: 'drop', labelTr: 'Klasik Damla', labelEn: 'Classic Drop'),
  crescentStar(id: 'crescent_star', labelTr: 'Ay-Yıldız', labelEn: 'Crescent & Star'),
  tulip(id: 'tulip', labelTr: 'Osmanlı Lalesi', labelEn: 'Ottoman Tulip'),
  inci(id: 'inci', labelTr: 'İnci Uç', labelEn: 'Pearl Tip');

  const TasselTip({
    required this.id,
    required this.labelTr,
    required this.labelEn,
  });

  final String id;
  final String labelTr;
  final String labelEn;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static TasselTip fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => drop);
}

class TesbihTheme {
  const TesbihTheme({
    required this.id,
    required this.nameTr,
    required this.nameEn,
    required this.subtitleTr,
    required this.subtitleEn,
    required this.cutLabelTr,
    required this.cutLabelEn,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkAccent,
    required this.swatchGradient,
    required this.stoneBaseRgb,
    required this.stoneGrainRgb,
    required this.patinaBaseRgb,
    required this.patinaGrainRgb,
    required this.stoneRoughness,
    required this.clearcoat,
    required this.clearcoatRoughness,
    required this.defaultMetal,
    required this.defaultTasselStyle,
  });

  final String id;
  final String nameTr;
  final String nameEn;
  final String subtitleTr;
  final String subtitleEn;
  final String cutLabelTr;
  final String cutLabelEn;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkAccent;
  final List<Color> swatchGradient;
  final List<int> stoneBaseRgb;
  final List<int> stoneGrainRgb;
  final List<int> patinaBaseRgb;
  final List<int> patinaGrainRgb;
  final double stoneRoughness;
  final double clearcoat;
  final double clearcoatRoughness;
  final EngravingMetal defaultMetal;
  final TasselStyle defaultTasselStyle;

  String name(AppLanguage lang) => lang == AppLanguage.tr ? nameTr : nameEn;
  String subtitle(AppLanguage lang) =>
      lang == AppLanguage.tr ? subtitleTr : subtitleEn;
  String cutLabel(AppLanguage lang) =>
      lang == AppLanguage.tr ? cutLabelTr : cutLabelEn;

  String beadAssetPath(int variant, {bool agedPatina = false}) => agedPatina
      ? 'assets/models/$id/bead_patina_${variant % 3}.glb'
      : 'assets/models/$id/bead_${variant % 3}.glb';

  String get markerAssetPath => 'assets/models/$id/marker.glb';
  String get cordAssetPath => 'assets/models/$id/cord_loop.glb';

  static String tasselBeadAssetPath(TasselStyle style) =>
      'assets/models/tassels/bead_${style.id}.glb';

  static String tasselTipAssetPath(TasselStyle style, TasselTip tip) =>
      'assets/models/tassels/tip_${tip.id}_${style.id}.glb';

  static const List<TesbihTheme> all = <TesbihTheme>[
    TesbihTheme(
      id: 'oltu',
      nameTr: 'Erzurum Oltu Taşı',
      nameEn: 'Erzurum Jet Stone',
      subtitleTr: 'Kadifemsi derin siyah, 925 gümüş',
      subtitleEn: 'Velvety obsidian black, 925 silver',
      cutLabelTr: 'Küre Kesim',
      cutLabelEn: 'Sphere Cut',
      inkPrimary: Color(0xFFE7ECF2),
      inkSecondary: Color(0xFF949DA8),
      inkAccent: Color(0xFFD5DDE8),
      swatchGradient: [Color(0xFF282C34), Color(0xFF0B0C0E)],
      stoneBaseRgb: [16, 17, 20],
      stoneGrainRgb: [30, 33, 39],
      patinaBaseRgb: [12, 13, 16],
      patinaGrainRgb: [25, 28, 34],
      stoneRoughness: 0.18,
      clearcoat: 0.65,
      clearcoatRoughness: 0.14,
      defaultMetal: EngravingMetal.silver925,
      defaultTasselStyle: TasselStyle.silverKazaz,
    ),
    TesbihTheme(
      id: 'kehribar',
      nameTr: 'Osmanlı Ateş Kehribar',
      nameEn: 'Ottoman Fire Amber',
      subtitleTr: 'Şeffaf ateş kırmızısı, 24K altın',
      subtitleEn: 'Transparent fire-ruby, 24K gold',
      cutLabelTr: 'Arpa Kesim',
      cutLabelEn: 'Barley Cut',
      inkPrimary: Color(0xFFF3DEC0),
      inkSecondary: Color(0xFFB58C5A),
      inkAccent: Color(0xFFE8B154),
      swatchGradient: [Color(0xFFE0280A), Color(0xFF4A0602)],
      stoneBaseRgb: [158, 68, 18],
      stoneGrainRgb: [218, 130, 36],
      patinaBaseRgb: [112, 24, 10],
      patinaGrainRgb: [180, 68, 18],
      stoneRoughness: 0.10,
      clearcoat: 0.95,
      clearcoatRoughness: 0.06,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'bal_kehribar',
      nameTr: 'Şeffaf Bal Kehribar',
      nameEn: 'Honey Crystal Amber',
      subtitleTr: 'Altın bal sarısı şeffaf cam, 24K altın',
      subtitleEn: 'Translucent golden honey glass, 24K gold',
      cutLabelTr: 'Arpa Kesim',
      cutLabelEn: 'Barley Cut',
      inkPrimary: Color(0xFFFFF0C8),
      inkSecondary: Color(0xFFC59B52),
      inkAccent: Color(0xFFFFCA4B),
      swatchGradient: [Color(0xFFFFD85A), Color(0xFFA84C04)],
      stoneBaseRgb: [215, 138, 22],
      stoneGrainRgb: [255, 210, 68],
      patinaBaseRgb: [176, 92, 12],
      patinaGrainRgb: [240, 165, 36],
      stoneRoughness: 0.08,
      clearcoat: 0.98,
      clearcoatRoughness: 0.05,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'damla_kehribar',
      nameTr: 'Damla / Zar Kehribar',
      nameEn: 'Milky Drop Amber',
      subtitleTr: 'Süt-bal hareli yarı saydam sıkma, 24K altın',
      subtitleEn: 'Opalescent honey-milk swirl, 24K gold',
      cutLabelTr: 'Arpa Kesim',
      cutLabelEn: 'Barley Cut',
      inkPrimary: Color(0xFFFFF1D0),
      inkSecondary: Color(0xFFC6A468),
      inkAccent: Color(0xFFF3C35F),
      swatchGradient: [Color(0xFFF7D57E), Color(0xFFC77D1A)],
      stoneBaseRgb: [224, 166, 62],
      stoneGrainRgb: [252, 224, 138],
      patinaBaseRgb: [195, 118, 28],
      patinaGrainRgb: [242, 185, 86],
      stoneRoughness: 0.12,
      clearcoat: 0.94,
      clearcoatRoughness: 0.07,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'yesim',
      nameTr: 'Zümrüt Yeşim',
      nameEn: 'Emerald Jade',
      subtitleTr: 'Derin yeşil mermerimsi taş, 24K altın',
      subtitleEn: 'Deep emerald stone, 24K gold',
      cutLabelTr: 'Küre Kesim',
      cutLabelEn: 'Sphere Cut',
      inkPrimary: Color(0xFFD8EDE0),
      inkSecondary: Color(0xFF739E84),
      inkAccent: Color(0xFF56C288),
      swatchGradient: [Color(0xFF349464), Color(0xFF0E3422)],
      stoneBaseRgb: [18, 86, 52],
      stoneGrainRgb: [48, 134, 86],
      patinaBaseRgb: [14, 68, 40],
      patinaGrainRgb: [38, 114, 70],
      stoneRoughness: 0.14,
      clearcoat: 0.85,
      clearcoatRoughness: 0.08,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'kuka',
      nameTr: 'Osmanlı Kuka Ağacı',
      nameEn: 'Ottoman Kuka Wood',
      subtitleTr: 'Çektikçe koyulaşan cilalı fındık kuka',
      subtitleEn: 'Antiqued walnut patina nut wood',
      cutLabelTr: 'Kapsül Kesim',
      cutLabelEn: 'Capsule Cut',
      inkPrimary: Color(0xFFEFDEC8),
      inkSecondary: Color(0xFFA88664),
      inkAccent: Color(0xFFD89D5C),
      swatchGradient: [Color(0xFF8C5228), Color(0xFF2E1406)],
      stoneBaseRgb: [118, 66, 28],
      stoneGrainRgb: [162, 98, 46],
      patinaBaseRgb: [46, 20, 8],
      patinaGrainRgb: [94, 46, 18],
      stoneRoughness: 0.22,
      clearcoat: 0.88,
      clearcoatRoughness: 0.08,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.silk,
    ),
    TesbihTheme(
      id: 'lapis',
      nameTr: 'Lapis Lazuli',
      nameEn: 'Lapis Lazuli',
      subtitleTr: 'Altın pirit ışıltılı gece mavisi, 24K altın',
      subtitleEn: 'Midnight ultramarine & gold pyrite, 24K gold',
      cutLabelTr: 'Küre Kesim',
      cutLabelEn: 'Sphere Cut',
      inkPrimary: Color(0xFFDCE6FA),
      inkSecondary: Color(0xFF7B93C4),
      inkAccent: Color(0xFFEBC05E),
      swatchGradient: [Color(0xFF2855B8), Color(0xFF0A173B)],
      stoneBaseRgb: [16, 46, 128],
      stoneGrainRgb: [42, 92, 202],
      patinaBaseRgb: [12, 34, 102],
      patinaGrainRgb: [36, 78, 178],
      stoneRoughness: 0.14,
      clearcoat: 0.92,
      clearcoatRoughness: 0.07,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'akik',
      nameTr: 'Yemen Akiki',
      nameEn: 'Yemeni Agate',
      subtitleTr: 'Kızıl-bordo hareli yarı saydam akik, 24K altın',
      subtitleEn: 'Banded carnelian agate stone, 24K gold',
      cutLabelTr: 'Küre Kesim',
      cutLabelEn: 'Sphere Cut',
      inkPrimary: Color(0xFFF7DFDC),
      inkSecondary: Color(0xFFB57874),
      inkAccent: Color(0xFFE46758),
      swatchGradient: [Color(0xFFB8251C), Color(0xFF3A0606)],
      stoneBaseRgb: [134, 24, 18],
      stoneGrainRgb: [198, 56, 38],
      patinaBaseRgb: [96, 14, 12],
      patinaGrainRgb: [162, 38, 24],
      stoneRoughness: 0.12,
      clearcoat: 0.94,
      clearcoatRoughness: 0.06,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'firuze',
      nameTr: 'İran Firuzesi',
      nameEn: 'Persian Turquoise',
      subtitleTr: 'Örümcek ağ damarlı gök turkuaz, 925 gümüş',
      subtitleEn: 'Spiderweb matrix sky turquoise, 925 silver',
      cutLabelTr: 'Küre Kesim',
      cutLabelEn: 'Sphere Cut',
      inkPrimary: Color(0xFFDFF9FB),
      inkSecondary: Color(0xFF72ABB3),
      inkAccent: Color(0xFF45D0DC),
      swatchGradient: [Color(0xFF45D0DC), Color(0xFF0C4E59)],
      stoneBaseRgb: [28, 160, 178],
      stoneGrainRgb: [72, 212, 224],
      patinaBaseRgb: [22, 138, 134],
      patinaGrainRgb: [58, 186, 176],
      stoneRoughness: 0.16,
      clearcoat: 0.84,
      clearcoatRoughness: 0.09,
      defaultMetal: EngravingMetal.silver925,
      defaultTasselStyle: TasselStyle.silverKazaz,
    ),
    TesbihTheme(
      id: 'kaplan_gozu',
      nameTr: 'Kaplan Gözü',
      nameEn: "Tiger's Eye",
      subtitleTr: 'Eğimle kayan ipeksi altın ışık bandı, 24K altın',
      subtitleEn: 'Chatoyant golden silk sheen, 24K gold',
      cutLabelTr: 'Küre Kesim',
      cutLabelEn: 'Sphere Cut',
      inkPrimary: Color(0xFFF6E7CA),
      inkSecondary: Color(0xFFB48C58),
      inkAccent: Color(0xFFE2A438),
      swatchGradient: [Color(0xFFE2A438), Color(0xFF2B1406)],
      stoneBaseRgb: [108, 60, 16],
      stoneGrainRgb: [226, 164, 56],
      patinaBaseRgb: [82, 42, 10],
      patinaGrainRgb: [196, 134, 38],
      stoneRoughness: 0.12,
      clearcoat: 0.93,
      clearcoatRoughness: 0.06,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'sedef',
      nameTr: 'Osmanlı Sedef',
      nameEn: 'Mother of Pearl',
      subtitleTr: 'İnci beyazı yanardöner sedef parıltısı, 925 gümüş',
      subtitleEn: 'Luminous iridescent pearl nacre, 925 silver',
      cutLabelTr: 'Küre Kesim',
      cutLabelEn: 'Sphere Cut',
      inkPrimary: Color(0xFFFAF7EE),
      inkSecondary: Color(0xFFB6B0A4),
      inkAccent: Color(0xFFE8E2D4),
      swatchGradient: [Color(0xFFFAF7EE), Color(0xFFA8A295)],
      stoneBaseRgb: [220, 214, 200],
      stoneGrainRgb: [248, 244, 234],
      patinaBaseRgb: [208, 198, 178],
      patinaGrainRgb: [238, 232, 214],
      stoneRoughness: 0.14,
      clearcoat: 0.86,
      clearcoatRoughness: 0.08,
      defaultMetal: EngravingMetal.silver925,
      defaultTasselStyle: TasselStyle.silverKazaz,
    ),
    TesbihTheme(
      id: 'ametist',
      nameTr: 'Kraliyet Ametisti',
      nameEn: 'Royal Amethyst',
      subtitleTr: 'Işık geçiren mor kristal kuvars, 925 gümüş',
      subtitleEn: 'Translucent violet crystal quartz, 925 silver',
      cutLabelTr: 'Arpa Kesim',
      cutLabelEn: 'Barley Cut',
      inkPrimary: Color(0xFFEEE2FF),
      inkSecondary: Color(0xFF9F82C7),
      inkAccent: Color(0xFFA955F7),
      swatchGradient: [Color(0xFFA955F7), Color(0xFF260947)],
      stoneBaseRgb: [108, 36, 178],
      stoneGrainRgb: [178, 102, 246],
      patinaBaseRgb: [82, 24, 142],
      patinaGrainRgb: [148, 76, 214],
      stoneRoughness: 0.09,
      clearcoat: 0.97,
      clearcoatRoughness: 0.05,
      defaultMetal: EngravingMetal.silver925,
      defaultTasselStyle: TasselStyle.silverKazaz,
    ),
    TesbihTheme(
      id: 'pelesenk',
      nameTr: 'Pelesenk Ağacı',
      nameEn: 'Ottoman Rosewood',
      subtitleTr: 'Kızıl-maun ince hareli doğal ahşap, 24K altın',
      subtitleEn: 'Crimson-mahogany grained rosewood, 24K gold',
      cutLabelTr: 'Kapsül Kesim',
      cutLabelEn: 'Capsule Cut',
      inkPrimary: Color(0xFFF3DDD6),
      inkSecondary: Color(0xFFAF7F74),
      inkAccent: Color(0xFFD66A58),
      swatchGradient: [Color(0xFF8F2E22), Color(0xFF290A08)],
      stoneBaseRgb: [102, 30, 22],
      stoneGrainRgb: [152, 54, 38],
      patinaBaseRgb: [58, 14, 10],
      patinaGrainRgb: [98, 28, 20],
      stoneRoughness: 0.20,
      clearcoat: 0.85,
      clearcoatRoughness: 0.09,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.silk,
    ),
    TesbihTheme(
      id: 'visne_kehribar',
      nameTr: 'Vişne Kehribar',
      nameEn: 'Cherry Amber',
      subtitleTr: 'Koyu vişne şeffaf sıkma, 24K altın',
      subtitleEn: 'Deep sour-cherry amber, 24K gold',
      cutLabelTr: 'Uzun Badem',
      cutLabelEn: 'Long Almond',
      inkPrimary: Color(0xFFF6DFE5),
      inkSecondary: Color(0xFFC28E9A),
      inkAccent: Color(0xFFE6A565),
      swatchGradient: [Color(0xFFC41840), Color(0xFF3E0514)],
      stoneBaseRgb: [132, 14, 38],
      stoneGrainRgb: [196, 36, 68],
      patinaBaseRgb: [86, 8, 24],
      patinaGrainRgb: [148, 22, 46],
      stoneRoughness: 0.09,
      clearcoat: 0.96,
      clearcoatRoughness: 0.05,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'malakit',
      nameTr: 'Malakit Taşı',
      nameEn: 'Malachite Stone',
      subtitleTr: 'Eşmerkezli zümrüt damarlı doğal taş, 24K altın',
      subtitleEn: 'Concentric banded emerald stone, 24K gold',
      cutLabelTr: 'Kesme Kesim',
      cutLabelEn: 'Faceted Cut',
      inkPrimary: Color(0xFFD6F5E3),
      inkSecondary: Color(0xFF6AB08A),
      inkAccent: Color(0xFF39C97E),
      swatchGradient: [Color(0xFF28B86A), Color(0xFF062614)],
      stoneBaseRgb: [10, 66, 36],
      stoneGrainRgb: [46, 168, 96],
      patinaBaseRgb: [8, 52, 28],
      patinaGrainRgb: [36, 142, 78],
      stoneRoughness: 0.13,
      clearcoat: 0.90,
      clearcoatRoughness: 0.07,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
    TesbihTheme(
      id: 'gumus',
      nameTr: '925 Gümüş',
      nameEn: '925 Sterling Silver',
      subtitleTr: 'Masif 925 ayar gümüş, işlemeli püskül',
      subtitleEn: 'Solid 925 sterling silver, engraved tassel',
      cutLabelTr: 'Silindir Kesim',
      cutLabelEn: 'Cylinder Cut',
      inkPrimary: Color(0xFFF0F4FA),
      inkSecondary: Color(0xFF9EA8B8),
      inkAccent: Color(0xFFD8E0EC),
      swatchGradient: [Color(0xFFF2F5FA), Color(0xFF707885)],
      stoneBaseRgb: [168, 174, 184],
      stoneGrainRgb: [232, 238, 246],
      patinaBaseRgb: [132, 138, 148],
      patinaGrainRgb: [204, 210, 222],
      stoneRoughness: 0.08,
      clearcoat: 0.95,
      clearcoatRoughness: 0.04,
      defaultMetal: EngravingMetal.silver925,
      defaultTasselStyle: TasselStyle.engravedMetal,
    ),
    TesbihTheme(
      id: 'saf_altin',
      nameTr: 'Saf Altın',
      nameEn: 'Pure Gold',
      subtitleTr: '24 ayar cilalı masif altın, altın zincir',
      subtitleEn: '24K polished solid gold, gold chain',
      cutLabelTr: 'Uzun Kesim',
      cutLabelEn: 'Long Cylinder',
      inkPrimary: Color(0xFFFFF4D2),
      inkSecondary: Color(0xFFCBB168),
      inkAccent: Color(0xFFD4AF37),
      swatchGradient: [Color(0xFFF6DF85), Color(0xFF9C7618)],
      stoneBaseRgb: [212, 175, 55],
      stoneGrainRgb: [244, 218, 128],
      patinaBaseRgb: [196, 158, 42],
      patinaGrainRgb: [232, 200, 104],
      stoneRoughness: 0.18,
      clearcoat: 0.0,
      clearcoatRoughness: 0.18,
      defaultMetal: EngravingMetal.gold24k,
      defaultTasselStyle: TasselStyle.goldSystem,
    ),
  ];

  static TesbihTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}

class DhikrItem {
  const DhikrItem({
    required this.id,
    required this.arabic,
    required this.titleTr,
    required this.titleEn,
    required this.meaningTr,
    required this.meaningEn,
    required this.targetPerRound,
    this.isCustom = false,
  });

  final String id;
  final String arabic;
  final String titleTr;
  final String titleEn;
  final String meaningTr;
  final String meaningEn;
  final int targetPerRound;
  final bool isCustom;

  /// Position inside the current target cycle for a running [total].
  int cycleProgress(int total) =>
      targetPerRound > 0 ? total % targetPerRound : total;

  /// Whole target cycles finished by [total].
  int cyclesDone(int total) =>
      targetPerRound > 0 ? total ~/ targetPerRound : 0;

  /// True when [total] has just reached a target boundary (never at 0).
  bool completesAt(int total) =>
      targetPerRound > 0 && total > 0 && total % targetPerRound == 0;

  String title(AppLanguage lang) => lang == AppLanguage.tr ? titleTr : titleEn;
  String meaning(AppLanguage lang) =>
      lang == AppLanguage.tr ? meaningTr : meaningEn;

  Map<String, dynamic> toJson() => {
        'id': id,
        'arabic': arabic,
        'titleTr': titleTr,
        'titleEn': titleEn,
        'meaningTr': meaningTr,
        'meaningEn': meaningEn,
        'targetPerRound': targetPerRound,
        'isCustom': isCustom,
      };

  factory DhikrItem.fromJson(Map<String, dynamic> json) => DhikrItem(
        id: json['id'] as String,
        arabic: (json['arabic'] as String?) ?? '',
        titleTr: json['titleTr'] as String,
        titleEn: (json['titleEn'] as String?) ?? (json['titleTr'] as String),
        meaningTr: (json['meaningTr'] as String?) ?? '',
        meaningEn: (json['meaningEn'] as String?) ?? '',
        targetPerRound: (json['targetPerRound'] as num?)?.toInt() ?? 33,
        isCustom: (json['isCustom'] as bool?) ?? true,
      );

  static const List<DhikrItem> defaults = <DhikrItem>[
    DhikrItem(
      id: 'tesbihat',
      arabic: 'سُبْحَانَ اللَّهِ · الْحَمْدُ لِلَّهِ · اللَّهُ أَكْبَرُ',
      titleTr: 'Tesbih-i Fatıma',
      titleEn: 'Tasbeeh-e-Fatimah',
      meaningTr: '33 Sübhanallah, 33 Elhamdülillah, 33 Allahu Ekber',
      meaningEn: 'Glory to Allah, Praise to Allah, Allah is Greatest',
      targetPerRound: 33,
    ),
    DhikrItem(
      id: 'istighfar',
      arabic: 'أَسْتَغْفِرُ اللَّهَ',
      titleTr: 'Estağfirullah',
      titleEn: 'Astaghfirullah',
      meaningTr: 'Allah’tan bağışlanma dilerim',
      meaningEn: 'I seek Allah’s forgiveness',
      targetPerRound: 33,
    ),
    DhikrItem(
      id: 'salavat',
      arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
      titleTr: 'Salavat-ı Şerife',
      titleEn: 'Durood Shareef',
      meaningTr: 'Allah’ım, Efendimiz Muhammed’e salat eyle',
      meaningEn: 'O Allah, send blessings upon Muhammad',
      targetPerRound: 33,
    ),
    DhikrItem(
      id: 'tevhid',
      arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ',
      titleTr: 'Kelime-i Tevhid',
      titleEn: 'Kalimah Tawhid',
      meaningTr: 'Allah’tan başka ilah yoktur',
      meaningEn: 'There is no god but Allah',
      targetPerRound: 33,
    ),
  ];

  static DhikrItem resolve(String? id, List<DhikrItem> custom) {
    final all = [...defaults, ...custom];
    return all.firstWhere((d) => d.id == id, orElse: () => defaults.first);
  }
}
