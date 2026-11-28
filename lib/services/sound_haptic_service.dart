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
  final Map<String, AudioPlayer> _preloaded = {};
  String? _preloadedFolder;
  int _poolIdx = 0;
  bool _audioContextConfigured = false;

  final List<int> _takeBag = [];
  int? _lastTake;

  /// Preloads all 10 bead/marker/imam WAVs for [themeId] into native low-latency
  /// SoundPool RAM (`PlayerMode.lowLatency`) so Android taps fire with <10ms lag.
  Future<void> preloadTheme(String themeId) async {
    if (kIsWeb) return;
    final folder = soundFolderForTheme(themeId);
    if (_preloadedFolder == folder && _preloaded.isNotEmpty) return;

    await _ensureAudioContext();

    final old = List<AudioPlayer>.from(_preloaded.values);
    _preloaded.clear();
    _preloadedFolder = folder;
    for (final p in old) {
      try {
        await p.dispose();
      } catch (_) {}
    }

    const files = <String>[
      'bead_1.wav',
      'bead_2.wav',
      'bead_3.wav',
      'bead_4.wav',
      'bead_5.wav',
      'bead_6.wav',
      'bead_7.wav',
      'bead_8.wav',
      'marker.wav',
      'imam.wav',
    ];
    for (final name in files) {
      final relPath = 'sounds/$folder/$name';
      try {
        final player = AudioPlayer();
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(relPath));
        _preloaded[relPath] = player;
      } catch (_) {
        // Ignore in unit tests or unsupported targets without platform channels.
      }
    }
  }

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
      case 'malakit':
        return 'yesim';
      case 'oltu':
      case 'sedef':
      case 'gumus':
      case 'saf_altin':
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
    final isGold = themeId == 'saf_altin';
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/bead_$take.wav',
      volume: isGold ? (params.volume * 1.06).clamp(0.40, 1.0) : params.volume,
      playbackRate: isGold
          ? (params.playbackRate * 0.88).clamp(0.80, 1.02)
          : params.playbackRate,
    );
  }

  /// Cord friction sound intentionally disabled per tactile audio feedback.
  Future<void> playCordSlide(
    String themeId, {
    double speed = 0.5,
  }) async {}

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
    final isGold = themeId == 'saf_altin';
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/marker.wav',
      volume: isGold ? (params.volume * 1.06).clamp(0.45, 1.0) : params.volume,
      playbackRate: isGold
          ? (params.playbackRate * 0.88).clamp(0.80, 1.02)
          : params.playbackRate,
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
    final isGold = themeId == 'saf_altin';
    await _playAsset(
      'sounds/${soundFolderForTheme(themeId)}/imam.wav',
      volume: isGold ? (params.volume * 1.06).clamp(0.45, 1.0) : params.volume,
      playbackRate: isGold
          ? (params.playbackRate * 0.88).clamp(0.80, 1.02)
          : params.playbackRate,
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
  }) async {
    try {
      await _ensureAudioContext();
      final preloaded = !kIsWeb ? _preloaded[assetRelativePath] : null;
      if (preloaded != null) {
        try {
          await preloaded.stop();
        } catch (_) {}
        await preloaded.setVolume(volume);
        try {
          await preloaded.setPlaybackRate(playbackRate);
        } catch (_) {}
        await preloaded.resume();
        return;
      }

      if (_pool.isEmpty) {
        _pool.addAll(
          List.generate(
            6,
            (_) => AudioPlayer()
              ..setReleaseMode(ReleaseMode.stop)
              ..setPlayerMode(
                kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency,
              ),
          ),
        );
      }
      final player = _pool[_poolIdx++ % _pool.length];
      await player.play(
        AssetSource(assetRelativePath),
        volume: volume,
        mode: kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency,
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
    for (final p in _preloaded.values) {
      await p.dispose();
    }
    _preloaded.clear();
    for (final p in _pool) {
      await p.dispose();
    }
    _pool.clear();
  }
}
