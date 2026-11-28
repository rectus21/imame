import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';

enum EngravingMetal {
  gold24k(
    id: 'gold24k',
    labelTr: '24K Sarı Altın',
    labelEn: '24K Yellow Gold',
    rgb: [236, 193, 94],
    roughness: 0.14,
    swatchColor: Color(0xFFEBC05E),
  ),
  silver925(
    id: 'silver925',
    labelTr: '925 Parlak Gümüş',
    labelEn: '925 Sterling Silver',
    rgb: [228, 233, 240],
    roughness: 0.16,
    swatchColor: Color(0xFFE4E9F0),
  );

  const EngravingMetal({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.rgb,
    required this.roughness,
    required this.swatchColor,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final List<int> rgb;
  final double roughness;
  final Color swatchColor;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static EngravingMetal fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => gold24k);
}

enum ScriptStyle {
  hat(id: 'hat', labelTr: 'Hat (Amiri)', labelEn: 'Calligraphy (Amiri)', fontFamily: 'Amiri', isItalic: false),
  calligraphy(
    id: 'calligraphy',
    labelTr: 'Kaligrafi',
    labelEn: 'Italic Serif',
    fontFamily: 'CormorantGaramond',
    isItalic: true,
  ),
  classic(
    id: 'classic',
    labelTr: 'Klasik',
    labelEn: 'Classic',
    fontFamily: 'Marcellus',
    isItalic: false,
  );

  const ScriptStyle({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.fontFamily,
    required this.isItalic,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final String fontFamily;
  final bool isItalic;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static ScriptStyle fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => calligraphy);
}

enum CraftMode {
  embossed(id: 'embossed', labelTr: 'Kabartma', labelEn: 'Embossed'),
  engraved(id: 'engraved', labelTr: 'Oyma Kakma', labelEn: 'Engraved Inlay');

  const CraftMode({
    required this.id,
    required this.labelTr,
    required this.labelEn,
  });

  final String id;
  final String labelTr;
  final String labelEn;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static CraftMode fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => embossed);
}

enum EngravingLayout {
  vertical(id: 'vertical', labelTr: 'Dikey İmame', labelEn: 'Vertical'),
  medallion(id: 'medallion', labelTr: 'Oval Madalyon', labelEn: 'Medallion');

  const EngravingLayout({
    required this.id,
    required this.labelTr,
    required this.labelEn,
  });

  final String id;
  final String labelTr;
  final String labelEn;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static EngravingLayout fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => vertical);
}

enum ImameShape {
  classic(
    id: 'classic',
    labelTr: 'Klasik Armut',
    labelEn: 'Classic Pear',
    shaderIndex: 0.0,
  ),
  slender(
    id: 'slender',
    labelTr: 'Süzme Saray',
    labelEn: 'Slender Palace',
    shaderIndex: 1.0,
  ),
  minaret(
    id: 'minaret',
    labelTr: 'Boğumlu Minare',
    labelEn: 'Ringed Minaret',
    shaderIndex: 2.0,
  ),
  tulip(
    id: 'tulip',
    labelTr: 'Lale Kadeh',
    labelEn: 'Ottoman Tulip',
    shaderIndex: 3.0,
  ),
  barrel(
    id: 'barrel',
    labelTr: 'Tok Fıçı',
    labelEn: 'Stout Barrel',
    shaderIndex: 4.0,
  );

  const ImameShape({
    required this.id,
    required this.labelTr,
    required this.labelEn,
    required this.shaderIndex,
  });

  final String id;
  final String labelTr;
  final String labelEn;
  final double shaderIndex;

  String label(AppLanguage lang) => lang == AppLanguage.tr ? labelTr : labelEn;

  static ImameShape fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => classic);
}

class EngravingConfig {
  const EngravingConfig({
    required this.text,
    required this.scriptStyle,
    required this.metal,
    required this.craftMode,
    required this.layout,
    this.shape = ImameShape.classic,
  });

  final String text;
  final ScriptStyle scriptStyle;
  final EngravingMetal metal;
  final CraftMode craftMode;
  final EngravingLayout layout;
  final ImameShape shape;

  static const EngravingConfig initial = EngravingConfig(
    text: 'İmame',
    scriptStyle: ScriptStyle.calligraphy,
    metal: EngravingMetal.gold24k,
    craftMode: CraftMode.embossed,
    layout: EngravingLayout.vertical,
    shape: ImameShape.classic,
  );

  static const List<String> hatPresets = <String>[
    'الله',
    'محمد',
    'سبحان الله',
    'ما شاء الله',
    'لا إله إلا الله',
  ];

  EngravingConfig copyWith({
    String? text,
    ScriptStyle? scriptStyle,
    EngravingMetal? metal,
    CraftMode? craftMode,
    EngravingLayout? layout,
    ImameShape? shape,
  }) {
    return EngravingConfig(
      text: text ?? this.text,
      scriptStyle: scriptStyle ?? this.scriptStyle,
      metal: metal ?? this.metal,
      craftMode: craftMode ?? this.craftMode,
      layout: layout ?? this.layout,
      shape: shape ?? this.shape,
    );
  }

  Map<String, String> toMap() => {
        'text': text,
        'scriptStyle': scriptStyle.id,
        'metal': metal.id,
        'craftMode': craftMode.id,
        'layout': layout.id,
        'shape': shape.id,
      };

  factory EngravingConfig.fromMap(Map<String, String?> map) {
    return EngravingConfig(
      text: map['text'] ?? initial.text,
      scriptStyle: ScriptStyle.fromId(map['scriptStyle']),
      metal: EngravingMetal.fromId(map['metal']),
      craftMode: CraftMode.fromId(map['craftMode']),
      layout: EngravingLayout.fromId(map['layout']),
      shape: ImameShape.fromId(map['shape']),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EngravingConfig &&
          text == other.text &&
          scriptStyle == other.scriptStyle &&
          metal == other.metal &&
          craftMode == other.craftMode &&
          layout == other.layout &&
          shape == other.shape;

  @override
  int get hashCode =>
      Object.hash(text, scriptStyle, metal, craftMode, layout, shape);
}
