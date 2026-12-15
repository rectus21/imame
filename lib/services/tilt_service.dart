import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Smoothly tracks studio light parallax & tassel gravity bias from mobile
/// accelerometer tilt or desktop/web pointer hover.
class TiltService {
  StreamSubscription<AccelerometerEvent>? _sub;
  bool _enabled = true;
  bool _active = false;

  double _targetX = 0.0;
  double _targetY = 0.0;
  double _tiltX = 0.0;
  double _tiltY = 0.0;
  double _paintedTiltX = double.infinity;
  double _paintedTiltY = double.infinity;

  double get tiltX => _enabled ? _tiltX : 0.0;
  double get tiltY => _enabled ? _tiltY : 0.0;
  bool get enabled => _enabled;
  bool get needsRepaint =>
      (tiltX - _paintedTiltX).abs() > 0.002 ||
      (tiltY - _paintedTiltY).abs() > 0.002;

  void markPainted() {
    _paintedTiltX = tiltX;
    _paintedTiltY = tiltY;
  }

  void setEnabled(bool value) {
    _enabled = value;
    _updateSubscription();
    if (!value) {
      _targetX = 0.0;
      _targetY = 0.0;
      _tiltX = 0.0;
      _tiltY = 0.0;
    }
  }

  void setActive(bool active) {
    _active = active;
    _updateSubscription();
  }

  void _updateSubscription() {
    if (kIsWeb) return;
    if (!_active || !_enabled) {
      _sub?.cancel();
      _sub = null;
      return;
    }
    if (_sub != null) return;
    try {
      _sub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (event) {
          if (!_active || !_enabled) return;
          // Normalize standard gravity (-9.8..9.8) into bounded studio offset
          _targetX = (-event.x / 9.81).clamp(-0.35, 0.35);
          _targetY = ((event.y - 4.5) / 9.81).clamp(-0.35, 0.35);
        },
        onError: (_) {},
        cancelOnError: false,
      );
    } catch (_) {
      // Gracefully ignore platforms without hardware sensors
    }
  }

  /// Accepts normalized pointer offset in [-1.0, +1.0] for web/desktop parallax.
  void setPointerNormalized(double nx, double ny) {
    if (!_enabled) return;
    _targetX = (nx * 0.28).clamp(-0.35, 0.35);
    _targetY = (ny * 0.24).clamp(-0.35, 0.35);
  }

  void tick(double dt) {
    final safeDt = dt.clamp(0.001, 0.05);
    final k = 1.0 - (dt <= 0 ? 0.0 : (1.0 - 0.14));
    final lerp = (safeDt * 8.0).clamp(0.0, 1.0);
    if (_enabled) {
      _tiltX += (_targetX - _tiltX) * lerp;
      _tiltY += (_targetY - _tiltY) * lerp;
      if ((_targetX - _tiltX).abs() < 0.0005) _tiltX = _targetX;
      if ((_targetY - _tiltY).abs() < 0.0005) _tiltY = _targetY;
    } else if (k > 0) {
      _tiltX = 0.0;
      _tiltY = 0.0;
    }
  }

  void dispose() {
    _sub?.cancel();
    _sub = null;
  }
}
