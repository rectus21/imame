import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/engraving_config.dart';
import '../models/favorite_design.dart';
import '../models/tesbih_theme.dart';
import '../services/imame_engraver.dart';
import '../services/tesbih_physics.dart';
import 'tasbeeh_canvas.dart';

/// What a preview image shows. Either a short strand piece (favorite cards)
/// or one front-view bead (stone swatches).
class BeadPreviewSpec {
  const BeadPreviewSpec.strand({
    required this.themeId,
    required this.cut,
    required this.cordRgb,
    required this.metal,
    required this.inlay,
    required this.size,
  }) : swatch = false;

  const BeadPreviewSpec.swatch({
    required this.themeId,
    required this.size,
  })  : swatch = true,
        cut = BeadCutStyle.sphere,
        cordRgb = const [0, 0, 0],
        metal = EngravingMetal.gold24k,
        inlay = false;

  final bool swatch;
  final String themeId;
  final BeadCutStyle cut;
  final List<double> cordRgb;
  final EngravingMetal metal;
  final bool inlay;

  /// Logical size.
  final Size size;

  String key(double dpr) {
    final w = size.width.round();
    final h = size.height.round();
    if (swatch) return 's|$themeId|${w}x$h@$dpr';
    final cord = cordRgb.map((e) => e.toStringAsFixed(2)).join(',');
    return 'c|$themeId|${resolveCutStyle(themeId, cut).id}|$cord|${metal.id}|'
        '$inlay|${w}x$h@$dpr';
  }
}

/// Renders bead previews with the real `bead.frag` once and caches them as
/// [ui.Image]s. Jobs run one at a time with a frame of breathing room between
/// them so opening the Atölye sheet never janks. Textures come from the shared
/// [ImameEngraver] cache.
class BeadPreviewCache {
  BeadPreviewCache({required this.shaders, required this.engraver});

  final TasbeehShaders shaders;
  final ImameEngraver engraver;

  final Map<String, ui.Image> _images = {};
  final Map<String, Future<ui.Image?>> _pending = {};
  final List<ui.FragmentShader> _beadShaders = [];
  Future<void> _tail = Future<void>.value();
  bool _disposed = false;

  @visibleForTesting
  int get debugImageCount => _images.length;

  ui.Image? peek(BeadPreviewSpec spec, double dpr) => _images[spec.key(dpr)];

  Future<ui.Image?> request(BeadPreviewSpec spec, double dpr) {
    final key = spec.key(dpr);
    final cached = _images[key];
    if (cached != null) return Future.value(cached);
    final inflight = _pending[key];
    if (inflight != null) return inflight;
    final job = _tail.then((_) => _render(key, spec, dpr));
    _tail = job.then((_) {}, onError: (_) {});
    _pending[key] = job;
    return job;
  }

  ui.FragmentShader _shaderAt(int i) {
    while (_beadShaders.length <= i) {
      _beadShaders.add(shaders.beadProgram.fragmentShader());
    }
    return _beadShaders[i];
  }

  Future<ui.Image?> _render(String key, BeadPreviewSpec spec, double dpr) async {
    try {
      if (_disposed) return null;
      final existing = _images[key];
      if (existing != null) return existing;
      final stone = await engraver.loadStoneTexture(spec.themeId);
      if (_disposed) return null;
      final w = (spec.size.width * dpr).round();
      final h = (spec.size.height * dpr).round();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
      if (spec.swatch) {
        _paintSwatch(canvas, spec, stone, w.toDouble(), h.toDouble(), dpr);
      } else {
        _paintStrand(canvas, spec, stone, w.toDouble(), h.toDouble(), dpr);
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(w, h);
      picture.dispose();
      if (_disposed) {
        image.dispose();
        return null;
      }
      _images[key] = image;
      // Let a frame go by before the next job starts.
      await Future<void>.delayed(const Duration(milliseconds: 24));
      return image;
    } catch (_) {
      return null;
    } finally {
      _pending.remove(key);
    }
  }

  // Same light as the main canvas with a centred tilt and the museum spot.
  static List<double> get _lightDir {
    const lx = -0.54, ly = -0.58, lz = 0.61;
    final len = math.sqrt(lx * lx + ly * ly + lz * lz);
    return [lx / len, ly / len, lz / len];
  }

  static const List<double> _lightColor = [1.00, 0.98, 0.96];

  void _drawBead(
    Canvas canvas,
    int shaderIndex,
    ui.Image stone,
    BeadPreviewSpec spec,
    double w,
    double h,
    double dpr, {
    required double cx,
    required double cy,
    required double rx,
    required double ry,
    required BeadShapeKind shape,
    required bool durak,
    required int slot,
    required double prox,
  }) {
    final theme = TesbihTheme.byId(spec.themeId);
    final base = theme.stoneBaseRgb.map((c) => c / 255.0).toList();
    final grain = theme.stoneGrainRgb.map((c) => c / 255.0).toList();
    final l = _lightDir;
    final shader = _shaderAt(shaderIndex);
    shader
      ..setFloat(0, w)
      ..setFloat(1, h)
      ..setFloat(2, cx)
      ..setFloat(3, cy)
      ..setFloat(4, rx)
      ..setFloat(5, ry)
      ..setFloat(6, shape.index.toDouble())
      ..setFloat(7, spec.swatch ? 0.35 : slot * 0.72)
      ..setFloat(8, beadMaterialIdFor(spec.themeId))
      ..setFloat(9, durak ? 1.0 : 0.0)
      ..setFloat(10, spec.metal.index.toDouble())
      ..setFloat(11, 0.0)
      ..setFloat(12, prox)
      ..setFloat(13, prox)
      ..setFloat(14, base[0])
      ..setFloat(15, base[1])
      ..setFloat(16, base[2])
      ..setFloat(17, grain[0])
      ..setFloat(18, grain[1])
      ..setFloat(19, grain[2])
      ..setFloat(20, 0.0)
      ..setFloat(21, spec.inlay ? 1.0 : 0.0)
      ..setFloat(22, l[0])
      ..setFloat(23, l[1])
      ..setFloat(24, l[2])
      ..setFloat(25, _lightColor[0])
      ..setFloat(26, _lightColor[1])
      ..setFloat(27, _lightColor[2])
      ..setFloat(28, beadSeedFor(slot))
      ..setImageSampler(0, stone);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: rx * 2 + 12 * dpr,
        height: ry * 2 + 12 * dpr,
      ),
      Paint()..shader = shader,
    );
  }

  void _paintSwatch(Canvas canvas, BeadPreviewSpec spec, ui.Image stone,
      double w, double h, double dpr) {
    final r = math.min(w, h) * 0.5 - 3.0 * dpr;
    final c = Offset(w / 2, h / 2);
    canvas.drawCircle(
      c.translate(r * 0.06, r * 0.10),
      r * 1.02,
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.2 * dpr),
    );
    _drawBead(canvas, 0, stone, spec, w, h, dpr,
        cx: c.dx,
        cy: c.dy,
        rx: r,
        ry: r,
        shape: BeadShapeKind.sphere,
        durak: false,
        slot: 3,
        prox: 0.0);
  }

  (BeadShapeKind, double) _shapeFor(BeadCutStyle cut) {
    switch (cut) {
      case BeadCutStyle.arpa:
        return (BeadShapeKind.arpa, 1.15);
      case BeadCutStyle.sphere:
        return (BeadShapeKind.sphere, 0.98);
      case BeadCutStyle.fici:
        return (BeadShapeKind.fici, 0.90);
      case BeadCutStyle.capsule:
        return (BeadShapeKind.capsule, 1.24);
      case BeadCutStyle.badem:
        return (BeadShapeKind.almond, 1.48);
      case BeadCutStyle.beyzi:
        return (BeadShapeKind.beyzi, 1.12);
      case BeadCutStyle.silindir:
        return (BeadShapeKind.silindir, 1.08);
      case BeadCutStyle.kesme:
        return (BeadShapeKind.kesme, 0.94);
      case BeadCutStyle.uzunKesim:
        return (BeadShapeKind.uzunKesim, 2.5);
      case BeadCutStyle.auto:
        return (BeadShapeKind.arpa, 1.15);
    }
  }

  void _paintStrand(Canvas canvas, BeadPreviewSpec spec, ui.Image stone,
      double w, double h, double dpr) {
    final cut = resolveCutStyle(spec.themeId, spec.cut);
    final (shape, ratio) = _shapeFor(cut);
    final gap = 4.0 * dpr;
    // 3 beads + 2 kuşak (durak); sized so the piece runs past the card edges
    // like a cut-out of a longer strand.
    final denom = 6 * ratio + 4 * 0.42;
    var rx = (h * 1.30 - 4 * gap) / denom;
    rx = rx.clamp(w * 0.09, w * 0.24);
    final ry = rx * ratio;
    final durakRx = rx * 0.96;
    final durakRy = rx * 0.42;

    final items = <({bool durak, double ry})>[
      (durak: false, ry: ry),
      (durak: true, ry: durakRy),
      (durak: false, ry: ry),
      (durak: true, ry: durakRy),
      (durak: false, ry: ry),
    ];
    var total = gap * (items.length - 1);
    for (final it in items) {
      total += it.ry * 2;
    }
    final cx = w / 2;
    var y = h / 2 - total / 2;
    // Centre the middle bead exactly.
    final midBeadCy = y + (ry * 2 + gap) * 1 + durakRy * 2 + gap + ry;
    y += h / 2 - midBeadCy;

    // Cord.
    final cw = (rx * 0.16).clamp(3.2 * dpr, 6.0 * dpr);
    final cr = spec.cordRgb;
    Color cc(double k) => Color.fromRGBO(
          (cr[0] * 255 * k).clamp(0, 255).round(),
          (cr[1] * 255 * k).clamp(0, 255).round(),
          (cr[2] * 255 * k).clamp(0, 255).round(),
          1,
        );
    final cordRect = Rect.fromLTWH(cx - cw / 2, 0, cw, h);
    canvas.drawRect(
      cordRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cordRect.left, 0),
          Offset(cordRect.right, 0),
          [cc(0.45), cc(1.35), cc(0.5)],
          const [0.0, 0.45, 1.0],
        ),
    );
    final twist = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 0.8 * dpr;
    for (var ty = 0.0; ty < h; ty += 2.6 * dpr) {
      canvas.drawLine(
          Offset(cordRect.left, ty), Offset(cordRect.right, ty + cw * 0.6), twist);
    }

    // Contact shadows.
    final centres = <double>[];
    var yy = y;
    for (final it in items) {
      centres.add(yy + it.ry);
      yy += it.ry * 2 + gap;
    }
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      final r = it.durak ? durakRx : rx;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + r * 0.10, centres[i] + it.ry * 0.07),
          width: r * 2.1,
          height: it.ry * 2.06,
        ),
        Paint()
          ..color = const Color(0x73000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.0 * dpr),
      );
    }

    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      _drawBead(canvas, i, stone, spec, w, h, dpr,
          cx: cx,
          cy: centres[i],
          rx: it.durak ? durakRx : rx,
          ry: it.ry,
          shape: it.durak ? BeadShapeKind.durak : shape,
          durak: it.durak,
          slot: i + 1,
          prox: 0.75);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final s in _beadShaders) {
      s.dispose();
    }
    _beadShaders.clear();
    for (final img in _images.values) {
      img.dispose();
    }
    _images.clear();
  }
}

/// Shows a [BeadPreviewCache] image, rendering it on first use. While loading
/// it draws a soft placeholder.
class BeadPreview extends StatefulWidget {
  const BeadPreview({
    super.key,
    required this.cache,
    required this.spec,
    this.placeholder,
  });

  final BeadPreviewCache cache;
  final BeadPreviewSpec spec;
  final Widget? placeholder;

  @override
  State<BeadPreview> createState() => _BeadPreviewState();
}

class _BeadPreviewState extends State<BeadPreview> {
  ui.Image? _image;
  String? _loadedKey;
  double _dpr = 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    _resolve();
  }

  @override
  void didUpdateWidget(covariant BeadPreview old) {
    super.didUpdateWidget(old);
    _resolve();
  }

  void _resolve() {
    final key = widget.spec.key(_dpr);
    if (key == _loadedKey) return;
    _loadedKey = key;
    final cached = widget.cache.peek(widget.spec, _dpr);
    if (cached != null) {
      _image = cached;
      return;
    }
    _image = null;
    unawaited(widget.cache.request(widget.spec, _dpr).then((img) {
      if (!mounted || img == null || _loadedKey != key) return;
      setState(() => _image = img);
    }));
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.spec.size;
    final img = _image;
    return SizedBox(
      width: size.width,
      height: size.height,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: img == null
            ? KeyedSubtree(
                key: const ValueKey('ph'),
                child: widget.placeholder ?? const SizedBox.expand(),
              )
            : RawImage(
                key: ValueKey(identityHashCode(img)),
                image: img,
                width: size.width,
                height: size.height,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ),
      ),
    );
  }
}
