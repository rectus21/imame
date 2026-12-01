import 'dart:math' as math;

import '../models/tesbih_theme.dart';

enum BeadShapeKind {
  sphere,
  arpa,
  fici,
  durak,
  capsule,
  almond,
  beyzi,
  silindir,
  kesme,
  uzunKesim,
}

enum TesbihEventType {
  beadCounted,
  markerPassed,
  roundCompleted,
  undone,
}

class TesbihStepEvent {
  const TesbihStepEvent({
    required this.type,
    required this.beadCount,
    required this.roundCount,
    required this.lifetimeCount,
  });

  final TesbihEventType type;
  final int beadCount;
  final int roundCount;
  final int lifetimeCount;
}

class StrandBeadRenderItem {
  const StrandBeadRenderItem({
    required this.slotIndex,
    required this.cx,
    required this.cy,
    required this.rx,
    required this.ry,
    required this.shape,
    required this.spin,
    required this.isMarker,
    required this.isDurak,
    required this.proxTop,
    required this.proxBot,
    required this.blurZ,
  });

  final int slotIndex;
  final double cx;
  final double cy;
  final double rx;
  final double ry;
  final BeadShapeKind shape;
  final double spin;
  final bool isMarker;
  final bool isDurak;
  final double proxTop;
  final double proxBot;
  final double blurZ;
}

class ImameRenderItem {
  const ImameRenderItem({
    required this.cx,
    required this.cy,
    required this.halfW,
    required this.halfH,
    required this.spin,
    required this.focusAlpha,
  });

  final double cx;
  final double cy;
  final double halfW;
  final double halfH;
  final double spin;
  final double focusAlpha;
}

class TasselRenderItem {
  const TasselRenderItem({
    required this.pivotX,
    required this.pivotY,
    required this.angle,
    required this.scale,
    required this.focusAlpha,
    this.angleVel = 0.0,
  });

  final double pivotX;
  final double pivotY;
  final double angle;
  final double angleVel;
  final double scale;
  final double focusAlpha;
}

class StrandOcclusion {
  const StrandOcclusion({
    required this.x,
    required this.y,
    required this.rx,
    required this.ry,
  });

  final double x;
  final double y;
  final double rx;
  final double ry;
}

class StrandRenderFrame {
  const StrandRenderFrame({
    required this.cordX,
    required this.spotY,
    required this.cordWidth,
    required this.cordTravelPx,
    required this.gapTopY,
    required this.gapBotY,
    required this.beads,
    required this.occlusions,
    this.imame,
    this.tassel,
  });

  final double cordX;
  final double spotY;
  final double cordWidth;
  final double cordTravelPx;
  final double gapTopY;
  final double gapBotY;
  final List<StrandBeadRenderItem> beads;
  final List<StrandOcclusion> occlusions;
  final ImameRenderItem? imame;
  final TasselRenderItem? tassel;
}

/// Rigid-body tasbeeh physics with an open central cord gap, tactile durak
/// pull resistance, and gravity/tilt tassel bias.
class TesbihPhysics {
  TesbihPhysics({
    int beadMode = 33,
    int initialCount = 0,
    int initialRound = 0,
    int initialLifetimeCount = 0,
  })  : _beadMode = beadMode == 99 ? 99 : 33,
        _round = initialRound.clamp(0, 99999),
        _lifetimeCount = initialLifetimeCount.clamp(0, 100000000) {
    _count = initialCount.clamp(0, _beadMode - 1);
  }

  static const double pullThreshold = 0.45;
  static const double slowUndoVelocityLimit = 620.0;

  int _beadMode;
  late int _count;
  int _round;
  int _lifetimeCount;

  double _dragProgress = 0.0;
  double _snapProgress = 0.0;
  double _camShift = 0.0;
  double _flightDist = 0.0;
  double _cordWorldSlots = 0.0;

  double _spinPhi = 0.0;
  double _spinVelocity = 0.0;

  /// Hard limit of the pendulum swing (about 46 degrees).
  static const double maxTasselAngle = 0.8;

  double _tasselAngle = 0.0;
  double _tasselAngleVel = 0.0;
  double _idlePhase = 0.0;

  double _imameSpotlight = 0.0;
  double _targetSpotlight = 0.0;
  double _sheetOffsetFrac = 0.0;
  double _targetSheetOffsetFrac = 0.0;
  double _studioRailFrac = 0.0;
  double _targetStudioRailFrac = 0.0;
  double _studioRailWidthPx = 0.0;
  double _materialWeight = 1.0;

  double _paintedDragProgress = double.infinity;
  double _paintedSnapProgress = double.infinity;
  double _paintedCamShift = double.infinity;
  double _paintedFlightDist = double.infinity;
  double _paintedCordWorldSlots = double.infinity;
  double _paintedSpinPhi = double.infinity;
  double _paintedTasselAngle = double.infinity;
  double _paintedImameSpotlight = double.infinity;
  double _paintedSheetOffsetFrac = double.infinity;
  double _paintedStudioRailFrac = double.infinity;

  static double materialWeightFor(String themeId) {
    switch (themeId) {
      case 'kehribar':
      case 'bal_kehribar':
      case 'damla_kehribar':
      case 'visne_kehribar':
      case 'kuka':
      case 'pelesenk':
        return 0.90;
      case 'malakit':
      case 'gumus':
        return 1.12;
      case 'saf_altin':
        return 1.28;
      default:
        return 1.00;
    }
  }

  void setMaterialWeight(double weight) {
    _materialWeight = weight.clamp(0.80, 1.35);
  }

  int get beadMode => _beadMode;
  int get count => _count;
  int get round => _round;
  int get lifetimeCount => _lifetimeCount;
  double get dragProgress => _dragProgress;
  double get spinPhi => _spinPhi;
  double get tasselAngle => _tasselAngle;
  double get imameSpotlight => _imameSpotlight;
  double get studioRailFrac => _studioRailFrac;

  /// Whether physics has moved far enough from the last rendered frame to be
  /// visible. The deliberately small tassel threshold filters the sub-pixel
  /// ambient breeze while preserving interaction and tilt motion.
  bool get needsRepaint =>
      (_dragProgress - _paintedDragProgress).abs() > 0.001 ||
      (_snapProgress - _paintedSnapProgress).abs() > 0.001 ||
      (_camShift - _paintedCamShift).abs() > 0.001 ||
      (_flightDist - _paintedFlightDist).abs() > 0.001 ||
      (_cordWorldSlots - _paintedCordWorldSlots).abs() > 0.001 ||
      (_spinPhi - _paintedSpinPhi).abs() > 0.001 ||
      (_tasselAngle - _paintedTasselAngle).abs() > 0.005 ||
      (_imameSpotlight - _paintedImameSpotlight).abs() > 0.001 ||
      (_sheetOffsetFrac - _paintedSheetOffsetFrac).abs() > 0.001 ||
      (_studioRailFrac - _paintedStudioRailFrac).abs() > 0.001;

  void markPainted() {
    _paintedDragProgress = _dragProgress;
    _paintedSnapProgress = _snapProgress;
    _paintedCamShift = _camShift;
    _paintedFlightDist = _flightDist;
    _paintedCordWorldSlots = _cordWorldSlots;
    _paintedSpinPhi = _spinPhi;
    _paintedTasselAngle = _tasselAngle;
    _paintedImameSpotlight = _imameSpotlight;
    _paintedSheetOffsetFrac = _sheetOffsetFrac;
    _paintedStudioRailFrac = _studioRailFrac;
  }

  bool get nextIsMarker {
    final m1 = _beadMode ~/ 3;
    final m2 = m1 * 2;
    return (_count + 1 == m1 || _count + 1 == m2);
  }

  double patinaProgress({required bool enabled}) =>
      enabled ? (_lifetimeCount / 500.0).clamp(0.0, 1.0) : 0.0;

  /// Switches between the 33 and 99 bead rounds without losing any counted
  /// beads. The position inside the current round is re-expressed in the new
  /// round size: going 99 -> 33 turns the surplus into whole 33-rounds (47
  /// becomes +1 round and count 14), going 33 -> 99 keeps count and round as
  /// they are (the count always fits). The lifetime total never changes.
  void setBeadMode(int mode) {
    final normalized = mode == 99 ? 99 : 33;
    if (_beadMode == normalized) return;
    _beadMode = normalized;
    _round = (_round + _count ~/ _beadMode).clamp(0, 99999);
    _count = _count % _beadMode;
    _dragProgress = 0.0;
    _snapProgress = 0.0;
    _camShift = 0.0;
    _flightDist = 0.0;
  }

  void setSpotlightMode(bool enabled, {bool sheetOpen = false}) {
    _targetSpotlight = enabled ? 1.0 : 0.0;
    _targetSheetOffsetFrac = sheetOpen ? 1.0 : 0.0;
  }

  void setStudioRailOpen(bool open, {double railWidthPx = 172.0}) {
    _targetStudioRailFrac = open ? 1.0 : 0.0;
    if (open) _studioRailWidthPx = railWidthPx;
  }

  void addSpinDelta(double deltaRadians, {double velocity = 0.0}) {
    _spinPhi += deltaRadians;
    if (velocity.abs() > 0.01) {
      _spinVelocity = velocity.clamp(-10.0, 10.0);
    }
    _tasselAngleVel += (deltaRadians * 3.4).clamp(-2.4, 2.4);
  }

  void setDragProgress(double p) {
    // Subtle heavier tactile resistance when pulling across a durak marker
    final scaled = (p > 0.0 && nextIsMarker) ? p * 0.78 : p;
    _dragProgress = scaled.clamp(-1.0, 1.0);
    _snapProgress = 0.0;
  }

  void impulseTassel(double angularImpulse) {
    _tasselAngleVel = (_tasselAngleVel + angularImpulse).clamp(-4.2, 4.2);
  }

  TesbihStepEvent? releaseDrag({required double pointerVelocityY}) {
    final p = _dragProgress;
    _dragProgress = 0.0;

    if (p >= pullThreshold) {
      return _advanceOne(startFrac: p);
    }

    if (p <= -pullThreshold &&
        pointerVelocityY.abs() <= slowUndoVelocityLimit) {
      final undone = undoOne();
      if (undone != null) return undone;
    }

    _snapProgress = p;
    impulseTassel(p * 0.45);
    return null;
  }

  /// Steps the counter back by one bead (slow upward pull and the on-screen
  /// "Geri Al" button share this). Returns null when there is nothing to undo.
  TesbihStepEvent? undoOne() {
    if (_count <= 0 && _round <= 0) return null;
    _dragProgress = 0.0;
    _snapProgress = 0.0;
    _camShift = -1.0;
    _cordWorldSlots -= 1.0;
    impulseTassel(-0.95);
    if (_count > 0) {
      _count -= 1;
    } else if (_round > 0) {
      _round -= 1;
      _count = _beadMode - 1;
    }
    if (_lifetimeCount > 0) _lifetimeCount -= 1;
    return TesbihStepEvent(
      type: TesbihEventType.undone,
      beadCount: _count,
      roundCount: _round,
      lifetimeCount: _lifetimeCount,
    );
  }

  TesbihStepEvent stepForward() {
    _dragProgress = 0.0;
    _snapProgress = 0.0;
    return _advanceOne(startFrac: 0.0);
  }

  TesbihStepEvent _advanceOne({required double startFrac}) {
    impulseTassel(1.15);
    _lifetimeCount += 1;
    _camShift = 1.0;
    _flightDist = (1.0 - startFrac).clamp(0.0, 1.0);
    _cordWorldSlots += 1.0;

    final m1 = _beadMode ~/ 3;
    final m2 = m1 * 2;

    if (_count + 1 >= _beadMode) {
      _count = 0;
      _round += 1;
      return TesbihStepEvent(
        type: TesbihEventType.roundCompleted,
        beadCount: _count,
        roundCount: _round,
        lifetimeCount: _lifetimeCount,
      );
    } else {
      _count += 1;
      final isMarker = (_count == m1 || _count == m2);
      return TesbihStepEvent(
        type: isMarker
            ? TesbihEventType.markerPassed
            : TesbihEventType.beadCounted,
        beadCount: _count,
        roundCount: _round,
        lifetimeCount: _lifetimeCount,
      );
    }
  }

  void reset({bool resetRounds = true}) {
    _count = 0;
    if (resetRounds) _round = 0;
    _dragProgress = 0.0;
    _snapProgress = 0.0;
    _camShift = 0.0;
    _flightDist = 0.0;
  }

  /// Applies beads counted externally (e.g. from the Android home screen widget)
  /// with full single/multi-round rollover.
  void applyExternalDelta(int delta) {
    if (delta <= 0) return;
    final totalInRound = _count + delta;
    final addedRounds = totalInRound ~/ _beadMode;
    _count = totalInRound % _beadMode;
    _round = (_round + addedRounds).clamp(0, 99999);
    _lifetimeCount = (_lifetimeCount + delta).clamp(0, 100000000);
  }

  void tick(double dt, {double gravityBiasX = 0.0}) {
    final safeDt = dt.clamp(0.001, 0.05);

    if (_snapProgress.abs() > 0.0005) {
      _snapProgress *= math.exp(-safeDt * 18.0);
    } else {
      _snapProgress = 0.0;
    }

    if (_camShift.abs() > 0.0005) {
      _camShift *= math.exp(-safeDt * 14.0);
    } else {
      _camShift = 0.0;
    }

    if (_flightDist > 0.0005) {
      _flightDist *= math.exp(-safeDt * 28.0);
    } else {
      _flightDist = 0.0;
    }

    if (_spinVelocity.abs() > 0.005) {
      _spinPhi += _spinVelocity * safeDt;
      _spinVelocity *= math.exp(-safeDt * 4.5);
    } else {
      _spinVelocity = 0.0;
    }

    _idlePhase += safeDt * 1.9;
    final restAngle = (gravityBiasX * 0.45).clamp(-0.22, 0.22);
    final breezeTorque = math.sin(_idlePhase) * 0.05;
    const pendK = 28.0;
    const pendDamp = 4.0;
    final pendAcc = (-pendK * (_tasselAngle - restAngle) -
            pendDamp * _tasselAngleVel +
            breezeTorque) /
        _materialWeight;
    _tasselAngleVel += pendAcc * safeDt;
    _tasselAngle = (_tasselAngle + _tasselAngleVel * safeDt)
        .clamp(-maxTasselAngle, maxTasselAngle);

    final blend = 1.0 - math.exp(-safeDt * 11.0);
    _imameSpotlight += (_targetSpotlight - _imameSpotlight) * blend;
    _sheetOffsetFrac += (_targetSheetOffsetFrac - _sheetOffsetFrac) * blend;
    _studioRailFrac += (_targetStudioRailFrac - _studioRailFrac) * blend;
    if ((_imameSpotlight - _targetSpotlight).abs() < 0.0005) {
      _imameSpotlight = _targetSpotlight;
    }
    if ((_sheetOffsetFrac - _targetSheetOffsetFrac).abs() < 0.0005) {
      _sheetOffsetFrac = _targetSheetOffsetFrac;
    }
    if ((_studioRailFrac - _targetStudioRailFrac).abs() < 0.0005) {
      _studioRailFrac = _targetStudioRailFrac;
    }
  }

  (BeadShapeKind, double) _resolveShape(String themeId, BeadCutStyle cutStyle) {
    switch (cutStyle) {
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
        switch (themeId) {
          case 'oltu':
            return (BeadShapeKind.fici, 0.90);
          case 'malakit':
            return (BeadShapeKind.kesme, 0.94);
          case 'gumus':
            return (BeadShapeKind.silindir, 1.08);
          case 'saf_altin':
            return (BeadShapeKind.uzunKesim, 2.5);
          case 'kuka':
          case 'pelesenk':
            return (BeadShapeKind.capsule, 1.22);
          case 'visne_kehribar':
            return (BeadShapeKind.almond, 1.48);
          case 'yesim':
          case 'lapis':
          case 'akik':
          case 'firuze':
          case 'kaplan_gozu':
          case 'sedef':
            return (BeadShapeKind.sphere, 0.98);
          case 'kehribar':
          case 'bal_kehribar':
          case 'damla_kehribar':
          case 'ametist':
          default:
            return (BeadShapeKind.arpa, 1.15);
        }
    }
  }

  StrandRenderFrame computeFrame({
    required double width,
    required double height,
    required String themeId,
    BeadCutStyle cutStyle = BeadCutStyle.auto,
    double beadSizeScale = 1.0,
  }) {
    final minDim = math.min(width, height);
    final effectiveRailW = _studioRailWidthPx > 0
        ? _studioRailWidthPx
        : (width * 0.42).clamp(158.0, 204.0);
    final shiftedCordX =
        ((width - effectiveRailW) * 0.5).clamp(width * 0.24, width * 0.45);
    final cordX = width * 0.5 + (shiftedCordX - width * 0.5) * _studioRailFrac;
    final centerY = height * (0.43 - _sheetOffsetFrac * 0.13);

    final is99 = _beadMode == 99;
    final (mainShape, ryRatio) = _resolveShape(themeId, cutStyle);
    final rawRx =
        (minDim * (is99 ? 0.084 : 0.110) * beadSizeScale.clamp(0.82, 1.18))
            .clamp(25.0, 50.0);
    // Keep elongated 2.5:1 Uzun Kesim beads cleanly framed across the cord.
    final baseRx = mainShape == BeadShapeKind.uzunKesim
        ? (rawRx * 0.72).clamp(20.0, 36.0)
        : rawRx;

    final baseRy = baseRx * ryRatio;
    const microGap = 3.0;
    final stepPx = 2.0 * baseRy + microGap;
    final gapHeight = math.min(baseRy * 1.9125, height * 0.18);
    final gapTopY = centerY - gapHeight * 0.5;
    final gapBotY = centerY + gapHeight * 0.5;

    final camOffsetPx = -_camShift * stepPx;

    final pull = (_dragProgress != 0.0 ? _dragProgress : _snapProgress);
    final downPull = pull.clamp(0.0, 1.0);
    final upUndo = (-pull).clamp(0.0, 1.0);

    final m1 = _beadMode ~/ 3;
    final m2 = m1 * 2;
    final strandOpacity = (1.0 - _imameSpotlight * 0.88).clamp(0.08, 1.0);

    final upperBeads = <StrandBeadRenderItem>[];
    final lowerBeads = <StrandBeadRenderItem>[];

    double lowerEdgeY = gapBotY + camOffsetPx;

    if (_imameSpotlight < 0.98) {
      var upEdgeY = gapTopY + camOffsetPx;
      for (var s = _count + 1; s <= _beadMode; s++) {
        final isMarker = (s == m1 || s == m2);
        final rx = isMarker ? baseRx * 0.96 : baseRx;
        final ry = isMarker ? baseRx * 0.42 : baseRy;
        final isActiveTop = (s == _count + 1);

        var cy = upEdgeY - ry;
        if (isActiveTop && downPull > 0.0001) {
          final span = (gapBotY - ry) - (gapTopY - ry);
          cy += span * downPull;
        }
        upEdgeY = (upEdgeY - 2.0 * ry) - microGap;

        if (cy < -baseRy * 1.6 || cy > height + baseRy * 1.6) continue;
        final edgeBlur = ((cy - centerY).abs() / (height * 0.50)).clamp(0.0, 1.0);

        upperBeads.add(StrandBeadRenderItem(
          slotIndex: s,
          cx: cordX,
          cy: cy,
          rx: rx,
          ry: ry,
          shape: isMarker ? BeadShapeKind.durak : mainShape,
          spin: _spinPhi + s * 0.72,
          isMarker: isMarker,
          isDurak: isMarker,
          proxTop: 0.0,
          proxBot: 0.0,
          blurZ: (edgeBlur * 1.1) + _imameSpotlight * 3.5,
        ));
      }

      for (var s = _count; s >= 1; s--) {
        final isMarker = (s == m1 || s == m2);
        final rx = isMarker ? baseRx * 0.96 : baseRx;
        final ry = isMarker ? baseRx * 0.42 : baseRy;
        final isTopLower = (s == _count);

        var cy = lowerEdgeY + ry;
        if (isTopLower && _flightDist > 0.0001) {
          cy -= (gapHeight - microGap) * _flightDist;
        } else if (isTopLower && upUndo > 0.0001) {
          final span = (gapBotY + ry) - (gapTopY + ry);
          cy -= span * upUndo;
        }
        lowerEdgeY += 2.0 * ry + microGap;

        if (cy < -baseRy * 1.6 || cy > height + baseRy * 1.6) continue;
        final edgeBlur = ((cy - centerY).abs() / (height * 0.50)).clamp(0.0, 1.0);

        lowerBeads.add(StrandBeadRenderItem(
          slotIndex: s,
          cx: cordX,
          cy: cy,
          rx: rx,
          ry: ry,
          shape: isMarker ? BeadShapeKind.durak : mainShape,
          spin: _spinPhi + s * 0.72,
          isMarker: isMarker,
          isDurak: isMarker,
          proxTop: 0.0,
          proxBot: 0.0,
          blurZ: (edgeBlur * 1.1) + _imameSpotlight * 3.5,
        ));
      }
    }

    final maxImameBotHalf = _imameSpotlight > 0.5
        ? (height * (0.38 - _sheetOffsetFrac * 0.11) - 44.0).clamp(72.0, 196.0)
        : 224.0;
    final scaleBoost = 1.0 + _imameSpotlight * 0.44 - _sheetOffsetFrac * 0.12;
    final imameHalfH = (baseRy * 2.10 * scaleBoost).clamp(80.0, maxImameBotHalf);
    final imameHalfW = (imameHalfH * (1.06 / (2.10 * ryRatio))).clamp(30.0, 76.0);

    final strandImameCy = lowerEdgeY + 2.0 + imameHalfH;
    final spotlightImameCy = height * (0.38 - _sheetOffsetFrac * 0.11);
    final imameCy = strandImameCy * (1.0 - _imameSpotlight) +
        spotlightImameCy * _imameSpotlight;

    final imameVisible =
        _imameSpotlight > 0.02 ||
            (imameCy - imameHalfH < height + 40.0 && imameCy + imameHalfH > -40.0);

    ImameRenderItem? imameItem;
    TasselRenderItem? tasselItem;
    if (imameVisible) {
      imameItem = ImameRenderItem(
        cx: cordX,
        cy: imameCy,
        halfW: imameHalfW,
        halfH: imameHalfH,
        spin: _spinPhi,
        focusAlpha: 1.0,
      );
      final tasselScale = imameHalfH * 0.92;
      tasselItem = TasselRenderItem(
        pivotX: cordX,
        pivotY: imameCy + imameHalfH - 2.0,
        angle: _tasselAngle,
        angleVel: _tasselAngleVel,
        scale: tasselScale,
        focusAlpha: 1.0,
      );
    }

    final allRaw = <StrandBeadRenderItem>[...upperBeads, ...lowerBeads]
      ..sort((a, b) => a.cy.compareTo(b.cy));

    final beads = <StrandBeadRenderItem>[];
    for (var i = 0; i < allRaw.length; i++) {
      final cur = allRaw[i];
      var proxTop = 0.0;
      var proxBot = 0.0;
      if (i > 0) {
        final gapTop = (cur.cy - cur.ry) - (allRaw[i - 1].cy + allRaw[i - 1].ry);
        proxTop = (1.0 - (gapTop / 16.0).clamp(0.0, 1.0));
      }
      if (i + 1 < allRaw.length) {
        final gapBot = (allRaw[i + 1].cy - allRaw[i + 1].ry) - (cur.cy + cur.ry);
        proxBot = (1.0 - (gapBot / 16.0).clamp(0.0, 1.0));
      } else if (imameItem != null &&
          (imameItem.cy - imameItem.halfH - (cur.cy + cur.ry)).abs() < 20.0) {
        proxBot = 0.85;
      }

      beads.add(StrandBeadRenderItem(
        slotIndex: cur.slotIndex,
        cx: cur.cx,
        cy: cur.cy,
        rx: cur.rx,
        ry: cur.ry,
        shape: cur.shape,
        spin: cur.spin,
        isMarker: cur.isMarker,
        isDurak: cur.isDurak,
        proxTop: proxTop * strandOpacity,
        proxBot: proxBot * strandOpacity,
        blurZ: cur.blurZ,
      ));
    }

    final occluders = <StrandOcclusion>[
      for (final b in beads)
        StrandOcclusion(x: b.cx, y: b.cy, rx: b.rx, ry: b.ry),
      if (imameItem != null)
        StrandOcclusion(
          x: imameItem.cx,
          y: imameItem.cy,
          rx: imameItem.halfW,
          ry: imameItem.halfH,
        ),
    ];
    occluders.sort(
      (a, b) => (a.y - centerY).abs().compareTo((b.y - centerY).abs()),
    );

    final cordTravelPx = _cordWorldSlots * stepPx + camOffsetPx;

    return StrandRenderFrame(
      cordX: cordX,
      spotY: _imameSpotlight > 0.5 ? imameCy : centerY,
      cordWidth: (baseRx * 0.115).clamp(3.2, 5.0),
      cordTravelPx: cordTravelPx,
      gapTopY: gapTopY,
      gapBotY: gapBotY,
      beads: beads,
      occlusions: occluders.take(4).toList(growable: false),
      imame: imameItem,
      tassel: tasselItem,
    );
  }
}
