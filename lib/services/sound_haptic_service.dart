import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SoundHapticService {
  SoundHapticService({math.Random? random}) : _rng = random ?? math.Random();

  final math.Random _rng;

  bool soundEnabled = true;
  bool hapticsEnabled = true;

  final List<AudioPlayer> _pool = [];
  AudioPlayer? _slidePlayer;
  int _poolIdx = 0;
  bool _audioContextConfigured = false;

  final List<int> _takeBag = [];
  int? _lastTake;

  DateTime _lastSlideAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _slideToggle = 0;

  @visibleForTesting
  String soundFolderForTheme(String themeId) {
    switch (themeId) {
      case 'bal_kehribar':
      case 'damla_kehribar':
      case 'visne_kehribar':
      case 'kehribar':
        return 'kehribar';
      case 'kuka':
      case 'pelesenk':
        return 'kuka';
      case 'lapis':
      case 'firuze':
      case 'kaplan_gozu':
        return 'lapis';
      case 'yesim':
      case 'akik':
      case 'ametist':
        return 'yesim';
      case 'oltu':
      case 'sedef':
      default:
        return 'oltu';
    }
  }

  @visibleForTesting
  int nextBeadTakeIndex() {
    if (_takeBag.isEmpty) {
      _takeBag.addAll(const [1, 2, 3, 4, 5, 6, 7, 8]);
      _takeBag.shuffle(_rng);
      if (_lastTake != null && _takeBag.first == _lastTake && _takeBag.length > 1) {
        final swap = _takeBag[1];
        _takeBag[1] = _takeBag[0];
        _takeBag[0] = swap;
      }
    }
    final take = _takeBag.removeAt(0);
    _lastTake = take;
    return take;
  }

  @visibleForTesting
  ({double volume, double playbackRate}) computePlaybackParams({
    required double intensity,
    double baseVolume = 0.86,
  }) {
    final clamped = intensity.clamp(0.0, 1.0);
    final volume = (baseVolume * (0.72 + 0.36 * clamped)).clamp(0.35, 0.98);
    final jitter = _rng.nextDouble() * 0.04 - 0.02;
    final playbackRate = (0.97 + 0.03 * clamped + jitter).clamp(0.95, 1.05);
    return (volume: volume, playbackRate: playbackRate);
  }

  Future<void> playBeadClick(
    String themeId, {
    double intensity = 0.72,
  }) async {
    if (hapticsEnabled && !kIsWeb) {
      HapticFeedback.selectionClick();
    }
    if (!soundEnabled) return;
    final take = nextBeadTakeIndex();
    final params = computePlaybackParams(intensity: intensity, baseVolume: 0.86);
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/bead_$take.wav',
      volume: params.volume,
      playbackRate: params.playbackRate,
    );
  }

  Future<void> playCordSlide(
    String themeId, {
    double speed = 0.5,
  }) async {
    if (!soundEnabled) return;
    final now = DateTime.now();
    if (now.difference(_lastSlideAt).inMilliseconds < 130) return;
    _lastSlideAt = now;
    final idx = (_slideToggle++ % 2) + 1;
    final s = speed.clamp(0.0, 1.0);
    final volume = 0.06 + 0.05 * s;
    final playbackRate = (0.96 + 0.08 * s).clamp(0.96, 1.04);
    _slidePlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/slide_$idx.wav',
      volume: volume,
      playbackRate: playbackRate,
      targetPlayer: _slidePlayer,
    );
  }

  Future<void> playMarker(
    String themeId, {
    double intensity = 0.94,
  }) async {
    if (hapticsEnabled && !kIsWeb) {
      HapticFeedback.mediumImpact();
      Future<void>.delayed(const Duration(milliseconds: 85), () {
        HapticFeedback.lightImpact();
      });
    }
    if (!soundEnabled) return;
    final params = computePlaybackParams(intensity: intensity, baseVolume: 0.94);
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/marker.wav',
      volume: params.volume,
      playbackRate: params.playbackRate,
    );
  }

  Future<void> playRoundComplete(
    String themeId, {
    double intensity = 0.96,
  }) async {
    if (hapticsEnabled && !kIsWeb) {
      HapticFeedback.heavyImpact();
    }
    if (!soundEnabled) return;
    final params = computePlaybackParams(intensity: intensity, baseVolume: 0.96);
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/imam.wav',
      volume: params.volume,
      playbackRate: params.playbackRate,
    );
  }

  Future<void> playUndo(String themeId) async {
    if (hapticsEnabled && !kIsWeb) {
      HapticFeedback.lightImpact();
    }
    if (!soundEnabled) return;
    final take = nextBeadTakeIndex();
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/bead_$take.wav',
      volume: 0.54,
      playbackRate: 0.94,
    );
  }

  Future<void> _ensureAudioContext() async {
    if (_audioContextConfigured || kIsWeb) return;
    _audioContextConfigured = true;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (_) {
      // Ignore in unit tests or unsupported desktop targets.
    }
  }

  Future<void> _playAsset(
    String assetRelativePath, {
    double volume = 0.8,
    double playbackRate = 1.0,
    AudioPlayer? targetPlayer,
  }) async {
    try {
      await _ensureAudioContext();
      if (targetPlayer == null && _pool.isEmpty) {
        _pool.addAll(
          List.generate(6, (_) => AudioPlayer()..setReleaseMode(ReleaseMode.stop)),
        );
      }
      final player = targetPlayer ?? _pool[_poolIdx++ % _pool.length];
      await player.play(
        AssetSource(assetRelativePath),
        volume: volume,
      );
      try {
        await player.setPlaybackRate(playbackRate);
      } catch (_) {
        // Some platforms only allow rate updates in certain player states; ignore safely.
      }
    } catch (_) {
      // Audio playback can be blocked before first user gesture on web; ignore gracefully.
    }
  }

  Future<void> dispose() async {
    await _slidePlayer?.dispose();
    for (final p in _pool) {
      await p.dispose();
    }
    _pool.clear();
  }
}
