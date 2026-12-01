import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/engraving_config.dart';
import '../models/tesbih_theme.dart';

typedef ImageAssetLoader = Future<ui.Image> Function(String assetPath);

/// Loads cached seamless macro stone textures and rasterizes razor-sharp
/// calligraphic glyph masks (`ui.Image`) consumed directly by the analytic
/// GLSL fragment shaders (`bead.frag` and `imame.frag`).
class ImameEngraver {
  ImameEngraver({ImageAssetLoader? imageAssetLoader})
      : _imageAssetLoader = imageAssetLoader ?? _decodeAsset;

  static const int texSize = 512;
  final ImageAssetLoader _imageAssetLoader;
  final Map<String, ui.Image> _stoneTextureCache = {};
  final Map<String, ui.Image> _backdropTextureCache = {};
  final Map<String, Future<ui.Image>> _stoneTextureLoads = {};
  final Map<String, Future<ui.Image>> _backdropTextureLoads = {};
  bool _disposed = false;

  @visibleForTesting
  int get debugStoneCacheCount => _stoneTextureCache.length;

  static Future<ui.Image> _decodeAsset(String path) async {
    final data = await rootBundle.load(path);
    final bytes =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  }

  /// Returns the bundled texture asset path for bespoke studio backdrops,
  /// or `null` when the backdrop is synthesized procedurally in `cord.frag`.
  static String? backdropAssetPath(StudioBackdrop backdrop) {
    switch (backdrop) {
      case StudioBackdrop.cini:
        return 'assets/textures/bg_cini.jpg';
      case StudioBackdrop.emerald:
        return 'assets/textures/bg_emerald.jpg';
      case StudioBackdrop.navyMarble:
        return 'assets/textures/bg_lacivert_mermer.jpg';
      case StudioBackdrop.burgundyVelvet:
        return 'assets/textures/bg_bordo_kadife.jpg';
      case StudioBackdrop.turquoiseCini:
        return 'assets/textures/bg_turkuaz_cini.jpg';
      case StudioBackdrop.fajrSky:
        return 'assets/textures/bg_fecir.jpg';
      case StudioBackdrop.walnut:
        return 'assets/textures/bg_ceviz.jpg';
      case StudioBackdrop.marble:
        return 'assets/textures/bg_mermer.jpg';
      case StudioBackdrop.goldenSmoke:
        return 'assets/textures/bg_altin_duman.jpg';
      case StudioBackdrop.lanternGlow:
        return 'assets/textures/bg_kandil_bokeh.jpg';
      case StudioBackdrop.woodenArch:
        return 'assets/textures/bg_ahsap_kemer.jpg';
      case StudioBackdrop.slate:
        return 'assets/textures/bg_arduvaz.jpg';
      case StudioBackdrop.istanbulNight:
        return 'assets/textures/bg_istanbul_gece.jpg';
      case StudioBackdrop.cognacLeather:
        return 'assets/textures/bg_deri.jpg';
      case StudioBackdrop.copperTray:
        return 'assets/textures/bg_bakir_tepsi.jpg';
      case StudioBackdrop.velvet:
      case StudioBackdrop.oled:
        return null;
    }
  }

  /// Synchronously returns a previously decoded backdrop texture if cached.
  ui.Image? cachedBackdropTexture(StudioBackdrop backdrop) {
    final path = backdropAssetPath(backdrop);
    if (path == null) return null;
    return _backdropTextureCache[path];
  }

  /// Loads and caches the GPU image for [backdrop], returning `null` for procedural ones.
  Future<ui.Image?> loadBackdropTexture(StudioBackdrop backdrop) async {
    if (_disposed) {
      throw StateError('ImameEngraver has been disposed');
    }
    final path = backdropAssetPath(backdrop);
    if (path == null) return null;
    final existing = _backdropTextureCache[path];
    if (existing != null) return existing;
    final pending = _backdropTextureLoads[path];
    if (pending != null) return pending;

    final load = _loadAndCacheBackdrop(path);
    _backdropTextureLoads[path] = load;
    try {
      return await load;
    } finally {
      if (identical(_backdropTextureLoads[path], load)) {
        _backdropTextureLoads.remove(path);
      }
    }
  }

  Future<ui.Image> _loadAndCacheBackdrop(String path) async {
    final image = await _imageAssetLoader(path);
    if (_disposed) {
      image.dispose();
      return image;
    }
    _backdropTextureCache[path] = image;
    return image;
  }

  /// Themes that ship a dedicated 1024px albedo (JPEG) instead of one of the
  /// shared macro textures.
  static const Set<String> dedicatedStoneThemes = {
    'akik',
    'ametist',
    'bal_kehribar',
    'damla_kehribar',
    'firuze',
    'kaplan_gozu',
    'kehribar',
    'kuka',
    'lapis',
    'malakit',
    'oltu',
    'pelesenk',
    'sedef',
    'visne_kehribar',
    'yesim',
  };

  /// Asset path of the stone texture used for [themeId].
  static String stoneTexturePath(String themeId, {bool agedPatina = false}) {
    if (dedicatedStoneThemes.contains(themeId)) {
      return 'assets/textures/${themeId}_albedo.jpg';
    }
    final assetTheme = _textureThemeKey(themeId);
    return 'assets/textures/${assetTheme}_imame_${agedPatina ? "patina" : "base"}.png';
  }

  static String _textureThemeKey(String themeId) {
    switch (themeId) {
      case 'gumus':
      case 'saf_altin':
        return 'oltu';
      default:
        return themeId;
    }
  }

  Future<ui.Image> loadStoneTexture(
    String themeId, {
    bool agedPatina = false,
  }) async {
    if (_disposed) {
      throw StateError('ImameEngraver has been disposed');
    }
    final path = stoneTexturePath(themeId, agedPatina: agedPatina);
    final key = path;
    final existing = _stoneTextureCache[key];
    if (existing != null) return existing;
    final pending = _stoneTextureLoads[key];
    if (pending != null) return pending;

    final load = _loadAndCacheStone(key, path);
    _stoneTextureLoads[key] = load;
    try {
      return await load;
    } finally {
      if (identical(_stoneTextureLoads[key], load)) {
        _stoneTextureLoads.remove(key);
      }
    }
  }

  Future<ui.Image> _loadAndCacheStone(String key, String path) async {
    final image = await _imageAssetLoader(path);
    if (_disposed) {
      image.dispose();
      return image;
    }
    _stoneTextureCache[key] = image;
    return image;
  }

  static bool containsArabic(String s) {
    for (final code in s.runes) {
      if ((code >= 0x0600 && code <= 0x06FF) ||
          (code >= 0x0750 && code <= 0x077F) ||
          (code >= 0xFB50 && code <= 0xFDFF) ||
          (code >= 0xFE70 && code <= 0xFEFF)) {
        return true;
      }
    }
    return false;
  }

  /// Renders ONLY the centered calligraphy/text (plus optional madalyon frame)
  /// onto a pure `#000000` canvas; top/bottom metallic hatime collars are
  /// synthesized procedurally in `shaders/imame.frag` for 360-degree seams.
  Future<ui.Image> renderGlyphMask(EngravingConfig config) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, texSize.toDouble(), texSize.toDouble()),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, texSize.toDouble(), texSize.toDouble()),
      Paint()..color = const Color(0xFF000000),
    );

    const cx = texSize * 0.5;
    const cy = texSize * 0.5;

    if (config.layout == EngravingLayout.medallion) {
      final frameRect =
          Rect.fromCenter(center: const Offset(cx, cy), width: 284, height: 404);
      final outerFrame = Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0;
      final innerFrame = Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0;
      canvas.drawOval(frameRect, outerFrame);
      canvas.drawOval(frameRect.deflate(14), innerFrame);
    }

    final trimmed = config.text.trim();
    if (trimmed.isNotEmpty) {
      final hasArabic = containsArabic(trimmed);
      final fontFamily = hasArabic ? 'Amiri' : config.scriptStyle.fontFamily;
      final fontStyle = (!hasArabic && config.scriptStyle.isItalic)
          ? FontStyle.italic
          : FontStyle.normal;

      final rotateVertical =
          config.layout == EngravingLayout.vertical && !hasArabic;

      final maxW = rotateVertical
          ? 440.0
          : (config.layout == EngravingLayout.medallion ? 238.0 : 356.0);
      final maxH = rotateVertical ? 260.0 : 340.0;
      var fontSize = hasArabic ? 176.0 : (rotateVertical ? 156.0 : 140.0);

      late TextPainter painter;
      for (var attempt = 0; attempt < 12; attempt++) {
        painter = TextPainter(
          text: TextSpan(
            text: trimmed,
            style: TextStyle(
              color: const Color(0xFFFFFFFF),
              fontFamily: fontFamily,
              fontStyle: fontStyle,
              fontWeight: FontWeight.w700,
              fontSize: fontSize,
              height: 1.04,
              letterSpacing: hasArabic ? 0.0 : 1.8,
            ),
          ),
          textDirection: hasArabic ? TextDirection.rtl : TextDirection.ltr,
          textAlign: TextAlign.center,
          maxLines: rotateVertical ? 1 : 2,
        )..layout(maxWidth: rotateVertical ? 460.0 : maxW);

        if (painter.width <= maxW && painter.height <= maxH) {
          break;
        }
        fontSize *= 0.90;
      }

      final strokePainter = TextPainter(
        text: TextSpan(
          text: trimmed,
          style: TextStyle(
            fontFamily: fontFamily,
            fontStyle: fontStyle,
            fontWeight: FontWeight.w700,
            fontSize: fontSize,
            height: 1.04,
            letterSpacing: hasArabic ? 0.0 : 1.8,
            foreground: Paint()
              ..color = const Color(0xFFFFFFFF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..strokeJoin = StrokeJoin.round,
          ),
        ),
        textDirection: hasArabic ? TextDirection.rtl : TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: rotateVertical ? 1 : 2,
      )..layout(maxWidth: rotateVertical ? 460.0 : maxW);

      canvas.save();
      canvas.translate(cx, cy);
      if (rotateVertical) {
        canvas.rotate(-math.pi * 0.5);
      }
      final offset = Offset(-painter.width * 0.5, -painter.height * 0.5);
      strokePainter.paint(canvas, offset);
      painter.paint(canvas, offset);
      canvas.restore();
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(texSize, texSize);
    picture.dispose();
    return img;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final img in _stoneTextureCache.values) {
      img.dispose();
    }
    _stoneTextureCache.clear();
    for (final img in _backdropTextureCache.values) {
      img.dispose();
    }
    _backdropTextureCache.clear();
    _stoneTextureLoads.clear();
    _backdropTextureLoads.clear();
  }
}
