import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/engraving_config.dart';
import '../models/tesbih_theme.dart';
import '../services/tesbih_physics.dart';
import '../services/tilt_service.dart';

/// Pre-compiled bundle of the 4 analytic GLSL fragment shaders.
/// Stable pseudo-random value in [0, 1) for a bead slot. Depends only on the
/// slot index, so a bead keeps its pattern while it slides or spins.
final Stopwatch _tasselStopwatch = Stopwatch()..start();

/// Seconds, wrapped so float precision in the shader stays good.
double _tasselClock() =>
    (_tasselStopwatch.elapsedMicroseconds / 1e6) % 600.0;

double beadSeedFor(int slotIndex) {
  final x = math.sin((slotIndex + 1) * 12.9898) * 43758.5453;
  return x - x.floorToDouble();
}

/// Shader material index of a stone theme (shared with the bead previews).
double beadMaterialIdFor(String themeId) {
  switch (themeId) {
    case 'oltu':
      return 0.0;
    case 'yesim':
      return 2.0;
    case 'bal_kehribar':
      return 3.0;
    case 'damla_kehribar':
      return 4.0;
    case 'kuka':
      return 5.0;
    case 'lapis':
      return 6.0;
    case 'akik':
      return 7.0;
    case 'firuze':
      return 8.0;
    case 'kaplan_gozu':
      return 9.0;
    case 'sedef':
      return 10.0;
    case 'ametist':
      return 11.0;
    case 'pelesenk':
      return 12.0;
    case 'visne_kehribar':
      return 13.0;
    case 'malakit':
      return 14.0;
    case 'gumus':
      return 15.0;
    case 'saf_altin':
      return 16.0;
    case 'kehribar':
    default:
      return 1.0;
  }
}

/// Cord colour: the explicit choice or the tassel style default.
List<double> cordRgbFor(CordColorOption cordColor, TasselStyle tasselStyle) {
  final overrideRgb = cordColor.rgb;
  if (overrideRgb != null) return overrideRgb;
  switch (tasselStyle) {
    case TasselStyle.goldSystem:
      return const [0.46, 0.36, 0.16];
    case TasselStyle.silk:
    case TasselStyle.ipekKamci:
    case TasselStyle.boncuklu:
      return const [0.16, 0.16, 0.18];
    case TasselStyle.sirma:
      return const [0.46, 0.36, 0.16];
    case TasselStyle.engravedMetal:
      return const [0.44, 0.42, 0.38];
    case TasselStyle.silverKazaz:
      return const [0.40, 0.42, 0.46];
  }
}

class TasbeehShaders {
  TasbeehShaders({
    required this.cordProgram,
    required this.beadProgram,
    required this.imameProgram,
    required this.tasselProgram,
  });

  final ui.FragmentProgram cordProgram;
  final ui.FragmentProgram beadProgram;
  final ui.FragmentProgram imameProgram;
  final ui.FragmentProgram tasselProgram;

  _ShaderPaint? _cord;
  _ShaderPaint? _imame;
  _ShaderPaint? _tassel;
  final List<_ShaderPaint> _beads = [];
  bool _disposed = false;

  _ShaderPaint get _cordLayer =>
      _cord ??= _ShaderPaint(cordProgram.fragmentShader());

  _ShaderPaint _beadLayerAt(int index) {
    while (_beads.length <= index) {
      _beads.add(_ShaderPaint(beadProgram.fragmentShader()));
    }
    return _beads[index];
  }

  _ShaderPaint get _imameLayer =>
      _imame ??= _ShaderPaint(imameProgram.fragmentShader());

  _ShaderPaint get _tasselLayer =>
      _tassel ??= _ShaderPaint(tasselProgram.fragmentShader());

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cord?.dispose();
    _imame?.dispose();
    _tassel?.dispose();
    for (final bead in _beads) {
      bead.dispose();
    }
    _beads.clear();
  }

  static Future<TasbeehShaders> load() async {
    final programs = await Future.wait([
      ui.FragmentProgram.fromAsset('shaders/cord.frag'),
      ui.FragmentProgram.fromAsset('shaders/bead.frag'),
      ui.FragmentProgram.fromAsset('shaders/imame.frag'),
      ui.FragmentProgram.fromAsset('shaders/tassel.frag'),
    ]);
    return TasbeehShaders(
      cordProgram: programs[0],
      beadProgram: programs[1],
      imameProgram: programs[2],
      tasselProgram: programs[3],
    );
  }
}

class _ShaderPaint {
  _ShaderPaint(this.shader) : paint = Paint()..shader = shader;

  final ui.FragmentShader shader;
  final Paint paint;

  void dispose() => shader.dispose();
}

class TasbeehCanvas extends StatelessWidget {
  const TasbeehCanvas({
    super.key,
    required this.shaders,
    required this.physics,
    required this.repaint,
    required this.theme,
    required this.engraving,
    required this.tasselStyle,
    required this.tasselTip,
    required this.atmosphere,
    required this.backdrop,
    required this.cordColor,
    required this.cutStyle,
    this.beadSize = BeadSizeOption.medium,
    required this.inlayEnabled,
    required this.tilt,
    required this.patinaLevel,
    required this.stoneImage,
    required this.glyphMaskImage,
    this.backdropImage,
  });

  final TasbeehShaders shaders;
  final TesbihPhysics physics;
  final Listenable repaint;
  final TesbihTheme theme;
  final EngravingConfig engraving;
  final TasselStyle tasselStyle;
  final TasselTip tasselTip;
  final StudioAtmosphere atmosphere;
  final StudioBackdrop backdrop;
  final CordColorOption cordColor;
  final BeadCutStyle cutStyle;
  final BeadSizeOption beadSize;
  final bool inlayEnabled;
  final TiltService tilt;
  final double patinaLevel;
  final ui.Image stoneImage;
  final ui.Image glyphMaskImage;
  final ui.Image? backdropImage;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return CustomPaint(
      painter: _TasbeehPainter(
        reduceMotion: reduceMotion,
        shaders: shaders,
        physics: physics,
        repaint: repaint,
        theme: theme,
        engraving: engraving,
        tasselStyle: tasselStyle,
        tasselTip: tasselTip,
        atmosphere: atmosphere,
        backdrop: backdrop,
        cordColor: cordColor,
        cutStyle: cutStyle,
        beadSize: beadSize,
        inlayEnabled: inlayEnabled,
        tilt: tilt,
        patinaLevel: patinaLevel,
        stoneImage: stoneImage,
        glyphMaskImage: glyphMaskImage,
        backdropImage: backdropImage,
      ),
      size: Size.infinite,
    );
  }
}

class _TasbeehPainter extends CustomPainter {
  _TasbeehPainter({
    required this.shaders,
    required this.physics,
    required this.reduceMotion,
    required Listenable repaint,
    required this.theme,
    required this.engraving,
    required this.tasselStyle,
    required this.tasselTip,
    required this.atmosphere,
    required this.backdrop,
    required this.cordColor,
    required this.cutStyle,
    required this.beadSize,
    required this.inlayEnabled,
    required this.tilt,
    required this.patinaLevel,
    required this.stoneImage,
    required this.glyphMaskImage,
    this.backdropImage,
  }) : super(repaint: repaint);

  final TasbeehShaders shaders;
  final TesbihPhysics physics;
  final bool reduceMotion;
  final TesbihTheme theme;
  final EngravingConfig engraving;
  final TasselStyle tasselStyle;
  final TasselTip tasselTip;
  final StudioAtmosphere atmosphere;
  final StudioBackdrop backdrop;
  final CordColorOption cordColor;
  final BeadCutStyle cutStyle;
  final BeadSizeOption beadSize;
  final bool inlayEnabled;
  final TiltService tilt;
  final double patinaLevel;
  final ui.Image stoneImage;
  final ui.Image glyphMaskImage;
  final ui.Image? backdropImage;

  double get _materialId => beadMaterialIdFor(theme.id);

  List<double> _lerpRgb01(List<int> a, List<int> b, double t) => [
        (a[0] + (b[0] - a[0]) * t) / 255.0,
        (a[1] + (b[1] - a[1]) * t) / 255.0,
        (a[2] + (b[2] - a[2]) * t) / 255.0,
      ];

  List<double> get _cordRgb => cordRgbFor(cordColor, tasselStyle);

  /// Silk tassel colour: follows the chosen cord colour; with the automatic
  /// cord it falls back to the deep burgundy swatch rather than near-black.
  List<double> get _silkRgb {
    final overrideRgb = cordColor.rgb;
    if (overrideRgb != null) return overrideRgb;
    return const [0.486, 0.153, 0.169];
  }

  List<double> get _causticTintRgb {
    switch (theme.id) {
      case 'kehribar':
        return const [0.95, 0.16, 0.02];
      case 'bal_kehribar':
        return const [1.00, 0.68, 0.08];
      case 'damla_kehribar':
        return const [0.98, 0.78, 0.28];
      case 'yesim':
        return const [0.06, 0.34, 0.16];
      case 'lapis':
        return const [0.04, 0.12, 0.36];
      case 'akik':
        return const [0.65, 0.08, 0.04];
      case 'firuze':
        return const [0.04, 0.22, 0.24];
      case 'kaplan_gozu':
        return const [0.35, 0.20, 0.03];
      case 'sedef':
        return const [0.32, 0.30, 0.28];
      case 'ametist':
        return const [0.55, 0.16, 0.92];
      case 'visne_kehribar':
        return const [0.85, 0.09, 0.24];
      case 'malakit':
        return const [0.04, 0.32, 0.14];
      case 'gumus':
        return const [0.22, 0.24, 0.28];
      case 'saf_altin':
        return const [0.38, 0.28, 0.06];
      case 'pelesenk':
      case 'kuka':
      case 'oltu':
      default:
        return const [0.0, 0.0, 0.0];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1 || size.height <= 1) return;

    final frame = physics.computeFrame(
      width: size.width,
      height: size.height,
      themeId: theme.id,
      cutStyle: cutStyle,
      beadSizeScale: beadSize.scale,
    );

    final baseRgb =
        _lerpRgb01(theme.stoneBaseRgb, theme.patinaBaseRgb, patinaLevel);
    final grainRgb =
        _lerpRgb01(theme.stoneGrainRgb, theme.patinaGrainRgb, patinaLevel);
    final matId = _materialId;
    final metalType = engraving.metal.index.toDouble();

    final lx = -0.54 + tilt.tiltX * 0.65;
    final ly = -0.58 + tilt.tiltY * 0.45;
    const lz = 0.61;
    final lLen = math.sqrt(lx * lx + ly * ly + lz * lz);
    final lDir = [lx / lLen, ly / lLen, lz / lLen];
    final lCol = atmosphere.lightColor;
    final bgTint = atmosphere.bgTint;

    // 1. Background studio pool + braided chiaroscuro cord + cast shadows & caustics
    final cordLayer = shaders._cordLayer;
    final cordShader = cordLayer.shader;
    final cordCol = _cordRgb;
    final imameItem = frame.imame;
    final hideBelowY =
        imameItem != null ? imameItem.cy : size.height + 100.0;
    cordShader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, frame.cordTravelPx)
      ..setFloat(3, cordCol[0])
      ..setFloat(4, cordCol[1])
      ..setFloat(5, cordCol[2])
      ..setFloat(6, frame.cordWidth)
      ..setFloat(7, frame.cordX)
      ..setFloat(8, frame.spotY)
      ..setFloat(9, hideBelowY);

    var idx = 10;
    for (var i = 0; i < 4; i++) {
      if (i < frame.occlusions.length) {
        final o = frame.occlusions[i];
        cordShader
          ..setFloat(idx++, o.x)
          ..setFloat(idx++, o.y)
          ..setFloat(idx++, o.rx)
          ..setFloat(idx++, o.ry);
      } else {
        cordShader
          ..setFloat(idx++, 0.0)
          ..setFloat(idx++, 0.0)
          ..setFloat(idx++, 0.0)
          ..setFloat(idx++, 0.0);
      }
    }
    final causticTint = _causticTintRgb;
    cordShader
      ..setFloat(26, causticTint[0])
      ..setFloat(27, causticTint[1])
      ..setFloat(28, causticTint[2])
      ..setFloat(29, lDir[0])
      ..setFloat(30, lDir[1])
      ..setFloat(31, lDir[2])
      ..setFloat(32, lCol[0])
      ..setFloat(33, lCol[1])
      ..setFloat(34, lCol[2])
      ..setFloat(35, bgTint[0])
      ..setFloat(36, bgTint[1])
      ..setFloat(37, bgTint[2])
      ..setFloat(38, backdrop.shaderIndex)
      ..setFloat(39, theme.inkAccent.r)
      ..setFloat(40, theme.inkAccent.g)
      ..setFloat(41, theme.inkAccent.b)
      ..setImageSampler(0, backdropImage ?? stoneImage);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      cordLayer.paint,
    );

    // 2. Analytic ray-traced stone beads & durak spacers
    for (var beadIndex = 0; beadIndex < frame.beads.length; beadIndex++) {
      final b = frame.beads[beadIndex];
      final beadLayer = shaders._beadLayerAt(beadIndex);
      final beadShader = beadLayer.shader;
      beadShader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, b.cx)
        ..setFloat(3, b.cy)
        ..setFloat(4, b.rx)
        ..setFloat(5, b.ry)
        ..setFloat(6, b.shape.index.toDouble())
        ..setFloat(7, b.spin)
        ..setFloat(8, matId)
        ..setFloat(9, b.isDurak ? 1.0 : 0.0)
        ..setFloat(10, metalType)
        ..setFloat(11, patinaLevel)
        ..setFloat(12, b.proxTop)
        ..setFloat(13, b.proxBot)
        ..setFloat(14, baseRgb[0])
        ..setFloat(15, baseRgb[1])
        ..setFloat(16, baseRgb[2])
        ..setFloat(17, grainRgb[0])
        ..setFloat(18, grainRgb[1])
        ..setFloat(19, grainRgb[2])
        ..setFloat(20, b.blurZ)
        ..setFloat(21, inlayEnabled ? 1.0 : 0.0)
        ..setFloat(22, lDir[0])
        ..setFloat(23, lDir[1])
        ..setFloat(24, lDir[2])
        ..setFloat(25, lCol[0])
        ..setFloat(26, lCol[1])
        ..setFloat(27, lCol[2])
        ..setFloat(28, beadSeedFor(b.slotIndex))
        ..setImageSampler(0, stoneImage);

      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(b.cx, b.cy),
          width: b.rx * 2.0 + 12.0,
          height: b.ry * 2.0 + 12.0,
        ),
        beadLayer.paint,
      );
    }

    // 3. Articulated swinging tassel
    final tassel = frame.tassel;
    if (tassel != null) {
      final tasselLayer = shaders._tasselLayer;
      final tasselShader = tasselLayer.shader;
      final silkRgb = _silkRgb;
      final beadRgb = [
        for (final c in theme.stoneBaseRgb)
          (c / 255.0 * 1.35 + 0.06).clamp(0.0, 1.0),
      ];
      tasselShader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, tassel.pivotX)
        ..setFloat(3, tassel.pivotY)
        ..setFloat(4, tassel.angle)
        ..setFloat(5, tassel.scale)
        ..setFloat(6, tasselStyle.index.toDouble())
        ..setFloat(7, tasselTip.index.toDouble())
        ..setFloat(8, tassel.focusAlpha)
        ..setFloat(9, lDir[0])
        ..setFloat(10, lDir[1])
        ..setFloat(11, lDir[2])
        ..setFloat(12, lCol[0])
        ..setFloat(13, lCol[1])
        ..setFloat(14, lCol[2])
        ..setFloat(15, reduceMotion ? 0.0 : _tasselClock())
        ..setFloat(16, reduceMotion ? 0.0 : tassel.angleVel)
        ..setFloat(17, silkRgb[0])
        ..setFloat(18, silkRgb[1])
        ..setFloat(19, silkRgb[2])
        ..setFloat(20, beadRgb[0])
        ..setFloat(21, beadRgb[1])
        ..setFloat(22, beadRgb[2]);

      // Dynamic rect: bounding box of the tassel's local box (|x| <= 0.5,
      // -0.05 <= y <= 1.56 in scale units) rotated by the current angle.
      final ca = math.cos(tassel.angle);
      final sa = math.sin(tassel.angle);
      var minX = double.infinity, maxX = -double.infinity;
      var minY = double.infinity, maxY = -double.infinity;
      for (final lx in const [-0.5, 0.5]) {
        for (final ly in const [-0.05, 1.56]) {
          final dx = lx * ca - ly * sa;
          final dy = lx * sa + ly * ca;
          if (dx < minX) minX = dx;
          if (dx > maxX) maxX = dx;
          if (dy < minY) minY = dy;
          if (dy > maxY) maxY = dy;
        }
      }
      final k = tassel.scale;
      canvas.drawRect(
        Rect.fromLTRB(
          tassel.pivotX + minX * k - 2.0,
          tassel.pivotY + minY * k - 2.0,
          tassel.pivotX + maxX * k + 2.0,
          tassel.pivotY + maxY * k + 2.0,
        ),
        tasselLayer.paint,
      );
    }

    // 4. Sculpted Ottoman Imame with gold/silver milgrain collars & engraving
    final imame = frame.imame;
    if (imame != null) {
      final imameLayer = shaders._imameLayer;
      final imameShader = imameLayer.shader;
      imameShader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, imame.cx)
        ..setFloat(3, imame.cy)
        ..setFloat(4, imame.halfW)
        ..setFloat(5, imame.halfH)
        ..setFloat(6, imame.spin)
        ..setFloat(7, matId)
        ..setFloat(8, metalType)
        ..setFloat(9, engraving.craftMode == CraftMode.embossed ? 1.0 : -1.0)
        ..setFloat(10, patinaLevel)
        ..setFloat(11, baseRgb[0])
        ..setFloat(12, baseRgb[1])
        ..setFloat(13, baseRgb[2])
        ..setFloat(14, grainRgb[0])
        ..setFloat(15, grainRgb[1])
        ..setFloat(16, grainRgb[2])
        ..setFloat(17, imame.focusAlpha)
        ..setFloat(18, lDir[0])
        ..setFloat(19, lDir[1])
        ..setFloat(20, lDir[2])
        ..setFloat(21, lCol[0])
        ..setFloat(22, lCol[1])
        ..setFloat(23, lCol[2])
        ..setFloat(24, engraving.shape.shaderIndex)
        ..setImageSampler(0, stoneImage)
        ..setImageSampler(1, glyphMaskImage);

      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(imame.cx, imame.cy),
          width: imame.halfW * 2.25 + 16.0,
          height: imame.halfH * 2.08 + 16.0,
        ),
        imameLayer.paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbeehPainter oldDelegate) =>
      oldDelegate.shaders != shaders ||
      oldDelegate.physics != physics ||
      oldDelegate.reduceMotion != reduceMotion ||
      oldDelegate.theme.id != theme.id ||
      oldDelegate.engraving != engraving ||
      oldDelegate.tasselStyle != tasselStyle ||
      oldDelegate.tasselTip != tasselTip ||
      oldDelegate.atmosphere != atmosphere ||
      oldDelegate.backdrop != backdrop ||
      oldDelegate.cordColor != cordColor ||
      oldDelegate.cutStyle != cutStyle ||
      oldDelegate.beadSize != beadSize ||
      oldDelegate.inlayEnabled != inlayEnabled ||
      oldDelegate.tilt != tilt ||
      oldDelegate.patinaLevel != patinaLevel ||
      oldDelegate.stoneImage != stoneImage ||
      oldDelegate.glyphMaskImage != glyphMaskImage ||
      oldDelegate.backdropImage != backdropImage;
}
