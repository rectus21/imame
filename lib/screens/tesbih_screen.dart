import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import '../models/engraving_config.dart';
import '../models/favorite_design.dart';
import '../models/tesbih_theme.dart';
import '../services/dhikr_history.dart';
import '../services/home_widget_service.dart';
import '../services/imame_engraver.dart';
import '../services/counter_sync.dart';
import '../services/sound_haptic_service.dart';
import '../services/storage_service.dart';
import '../services/tesbih_physics.dart';
import '../services/tilt_service.dart';
import '../widgets/bead_preview.dart';
import '../widgets/counter_actions.dart';
import '../widgets/dhikr_picker_sheet.dart';
import '../widgets/engraving_sheet.dart';
import '../widgets/fit_title.dart';
import '../widgets/imame_toast.dart';
import '../widgets/nefes_ring.dart';
import '../widgets/pocket_mode_overlay.dart';
import '../widgets/quick_bar.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/sheet_theme.dart';
import '../widgets/stats_sheet.dart';
import '../widgets/studio_rail.dart';
import '../widgets/tasbeeh_canvas.dart';
import '../widgets/tesbihat_guide_sheet.dart';

enum _DragAxis { undecided, pull, spin }

class TesbihScreen extends StatefulWidget {
  const TesbihScreen({super.key});

  @override
  State<TesbihScreen> createState() => _TesbihScreenState();
}

class _TesbihScreenState extends State<TesbihScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final StorageService _storage = StorageService();
  final SoundHapticService _audio = SoundHapticService();
  final ImameEngraver _engraver = ImameEngraver();
  final HomeWidgetService _homeWidget = HomeWidgetService();
  final TiltService _tilt = TiltService();
  final FocusNode _focusNode = FocusNode();
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  late final CounterSync _sync =
      CounterSync(storage: _storage, homeWidget: _homeWidget);

  late TesbihPhysics _physics;
  TesbihTheme _theme = TesbihTheme.all.first;
  DhikrItem _dhikr = DhikrItem.defaults.first;
  List<DhikrItem> _customDhikrs = [];
  EngravingConfig _engraving = EngravingConfig.initial;
  TasselStyle _tasselStyle = TasselStyle.silverKazaz;
  TasselTip _tasselTip = TasselTip.drop;
  StudioAtmosphere _atmosphere = StudioAtmosphere.museum;
  StudioBackdrop _backdrop = StudioBackdrop.velvet;
  CordColorOption _cordColor = CordColorOption.auto;
  BeadCutStyle _cutStyle = BeadCutStyle.auto;
  BeadSizeOption _beadSize = BeadSizeOption.medium;
  bool _inlayEnabled = false;
  AppLanguage _language = AppLanguage.tr;
  bool _tapToCount = true;
  bool _patinaEnabled = true;
  bool _zenModeEnabled = true;
  bool _tiltLightEnabled = true;
  bool _volumeKeyCountEnabled = true;
  Map<String, int> _dailyCounts = {};
  DhikrHistory _history = DhikrHistory.empty;

  TasbeehShaders? _shaders;
  BeadPreviewCache? _previews;
  List<FavoriteDesign> _favorites = const [];
  ui.Image? _stoneImage;
  ui.Image? _glyphMaskImage;
  ui.Image? _backdropImage;
  int _stoneLoadToken = 0;
  int _glyphLoadToken = 0;
  int _backdropLoadToken = 0;
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;

  bool _initializing = true;
  String? _initError;
  bool _showcaseMode = false;
  bool _resetArmed = false;
  bool _zenHidden = false;
  bool _studioRailOpen = false; // true while the Atölye sheet is open
  bool _pendingImameSheet = false;
  bool _pendingShowcase = false;
  QuickBarTab _quickActive = QuickBarTab.zikir;
  bool _tasselTabFocused = false;
  bool _pocketMode = false;
  int _scaledSheetDepth = 0;
  bool get _backdropScaled => _scaledSheetDepth > 0;
  int _guideStepIndex = 0;
  int _sessionSteps = 0;
  int _bootTaps = 0; // taps made while the saved state was still loading
  Timer? _resetArmTimer;
  Timer? _zenIdleTimer;
  Timer? _zenWakeTimer;

  static const Color _mutedInk = ImameSheetTheme.mutedInk;

  _DragAxis _dragAxis = _DragAxis.undecided;
  double _accumDx = 0.0;
  double _accumDy = 0.0;
  static const double _pixelsPerPull = 110.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _physics = TesbihPhysics();
    _boot();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_initializing) {
      unawaited(_syncPendingWidgetDelta());
    }
  }

  Future<void> _pushWidgetSnapshot() async {
    final beadCount = _physics.count;
    final beadMode = _physics.beadMode;
    final roundCount = _physics.round;
    final lifetimeCount = _physics.lifetimeCount;
    final dailyCounts = Map<String, int>.from(_dailyCounts);
    final history = _history;
    final widgetSnapshot = WidgetSnapshot.fromAppState(
      dhikr: _dhikr,
      beadCount: beadCount,
      beadMode: beadMode,
      roundCount: roundCount,
      lifetimeCount: lifetimeCount,
      dailyCounts: dailyCounts,
      language: _language,
      hapticsEnabled: _audio.hapticsEnabled,
      accentColor: _theme.inkAccent,
    );
    await _sync.saveSnapshot(
      CounterPersist(
        beadCount: beadCount,
        roundCount: roundCount,
        lifetimeCount: lifetimeCount,
        dailyCounts: dailyCounts,
        history: history,
      ),
      widget: widgetSnapshot,
    );
  }

  Future<void> _syncPendingWidgetDelta() async {
    try {
      final credited = await _sync.consumeWidgetDelta((delta) {
        // Not mounted: throw so the taps stay claimed and are re-delivered
        // (and recognised by their id) on the next launch.
        if (!mounted) throw StateError('screen disposed');
        final now = DateTime.now();
        final key = StorageService.dateKey(now);
        final updatedDaily = Map<String, int>.from(_dailyCounts);
        updatedDaily[key] = (updatedDaily[key] ?? 0) + delta;
        final updatedHistory = _history.record(
          _dhikr.id,
          now,
          amount: delta,
          titleTr: _dhikr.titleTr,
          titleEn: _dhikr.titleEn,
        );
        setState(() {
          _physics.applyExternalDelta(delta);
          _dailyCounts = updatedDaily;
          _history = updatedHistory;
        });
        return CounterPersist(
          beadCount: _physics.count,
          roundCount: _physics.round,
          lifetimeCount: _physics.lifetimeCount,
          dailyCounts: updatedDaily,
          history: updatedHistory,
        );
      });
      if (credited > 0 && mounted) await _pushWidgetSnapshot();
    } catch (_) {
      // Left in flight on purpose; retried on the next resume / launch.
    }
  }

  Future<void> _boot() async {
    try {
      final saved = await _storage.load();
      final theme = TesbihTheme.byId(saved.themeId);
      final dhikr = DhikrItem.resolve(saved.dhikrId, saved.customDhikrs);
      _audio.soundEnabled = saved.soundEnabled;
      _audio.hapticsEnabled = saved.hapticsEnabled;
      unawaited(_audio.preloadTheme(theme.id));
      _tilt.setEnabled(saved.tiltLightEnabled);
      _tilt.start();

      _physics = TesbihPhysics(
        beadMode: saved.beadMode,
        initialCount: saved.beadCount,
        initialRound: saved.roundCount,
        initialLifetimeCount: saved.lifetimeCount,
      )..setMaterialWeight(TesbihPhysics.materialWeightFor(theme.id));

      final bootDailyCounts = Map<String, int>.from(saved.dailyCounts);
      var bootHistory = saved.history;
      await _sync.consumeWidgetDelta((delta) {
        _physics.applyExternalDelta(delta);
        final key = StorageService.dateKey(DateTime.now());
        bootDailyCounts[key] = (bootDailyCounts[key] ?? 0) + delta;
        bootHistory = bootHistory.record(
          dhikr.id,
          DateTime.now(),
          amount: delta,
          titleTr: dhikr.titleTr,
          titleEn: dhikr.titleEn,
        );
        return CounterPersist(
          beadCount: _physics.count,
          roundCount: _physics.round,
          lifetimeCount: _physics.lifetimeCount,
          dailyCounts: bootDailyCounts,
          history: bootHistory,
        );
      });

      final patina = _physics.patinaProgress(enabled: saved.patinaEnabled);
      final results = await Future.wait([
        TasbeehShaders.load(),
        _engraver.loadStoneTexture(theme.id, agedPatina: patina >= 0.45),
        _engraver.renderGlyphMask(saved.engraving),
        _engraver.loadBackdropTexture(saved.backdrop),
      ]);

      if (!mounted) {
        (results[0] as TasbeehShaders).dispose();
        (results[2] as ui.Image).dispose();
        return;
      }

      setState(() {
        _theme = theme;
        _dhikr = dhikr;
        _customDhikrs = saved.customDhikrs;
        _engraving = saved.engraving;
        _tasselStyle = saved.tasselStyle;
        _tasselTip = saved.tasselTip;
        _atmosphere = saved.atmosphere;
        _backdrop = saved.backdrop;
        _cordColor = saved.cordColor;
        _cutStyle = saved.cutStyle;
        _beadSize = saved.beadSize;
        _inlayEnabled = saved.inlayEnabled;
        _language = saved.language;
        _tapToCount = saved.tapToCountEnabled;
        _patinaEnabled = saved.patinaEnabled;
        _zenModeEnabled = saved.zenModeEnabled;
        _tiltLightEnabled = saved.tiltLightEnabled;
        _volumeKeyCountEnabled = saved.volumeKeyCountEnabled;
        _dailyCounts = bootDailyCounts;
        _history = bootHistory;
        _shaders = results[0] as TasbeehShaders;
        _previews =
            BeadPreviewCache(shaders: _shaders!, engraver: _engraver);
        _favorites = saved.favorites;
        _stoneImage = results[1] as ui.Image;
        _glyphMaskImage = results[2] as ui.Image;
        _backdropImage = results[3] as ui.Image?;
        _initializing = false;
      });

      unawaited(_pushWidgetSnapshot());
      _ticker = createTicker(_onTick)..start();
      for (; _bootTaps > 0; _bootTaps--) {
        unawaited(_handleStepEvent(_physics.stepForward()));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initError = e.toString();
        _initializing = false;
      });
    }
  }

  void _onTick(Duration elapsed) {
    if (_pocketMode) {
      _lastTick = elapsed;
      return;
    }
    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    _tilt.tick(dt);
    _physics.tick(dt, gravityBiasX: _tilt.tiltX);
    if (_tilt.needsRepaint || _physics.needsRepaint) {
      _tilt.markPainted();
      _physics.markPainted();
      _paintTick.value++;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stoneLoadToken++;
    _glyphLoadToken++;
    _backdropLoadToken++;
    ImameToast.dismiss();
    _resetArmTimer?.cancel();
    _zenIdleTimer?.cancel();
    _zenWakeTimer?.cancel();
    _ticker?.dispose();
    _previews?.dispose();
    _shaders?.dispose();
    _paintTick.dispose();
    _focusNode.dispose();
    _glyphMaskImage?.dispose();
    _engraver.dispose();
    _tilt.dispose();
    unawaited(_audio.dispose());
    super.dispose();
  }

  void _revealZenChrome() {
    _zenIdleTimer?.cancel();
    _zenWakeTimer?.cancel();
    if (_zenHidden) {
      setState(() => _zenHidden = false);
    }
  }

  void _scheduleZenFadeOnStep() {
    if (!_zenModeEnabled || _showcaseMode || _studioRailOpen) return;
    _sessionSteps++;
    if (_sessionSteps >= 3 && !_zenHidden) {
      _zenIdleTimer?.cancel();
      _zenIdleTimer = Timer(const Duration(milliseconds: 3500), () {
        if (mounted && _zenModeEnabled && !_showcaseMode) {
          setState(() => _zenHidden = true);
        }
      });
    }
    _zenWakeTimer?.cancel();
    _zenWakeTimer = Timer(const Duration(seconds: 7), () {
      if (mounted && _zenHidden) {
        setState(() => _zenHidden = false);
      }
    });
  }

  Future<void> _refreshStoneTexture() async {
    if (!mounted) return;
    final token = ++_stoneLoadToken;
    final patina = _physics.patinaProgress(enabled: _patinaEnabled);
    final img =
        await _engraver.loadStoneTexture(_theme.id, agedPatina: patina >= 0.45);
    if (!mounted || token != _stoneLoadToken) return;
    setState(() => _stoneImage = img);
  }

  Future<void> _refreshGlyphMask(EngravingConfig cfg) async {
    if (!mounted) return;
    final token = ++_glyphLoadToken;
    final nextMask = await _engraver.renderGlyphMask(cfg);
    if (!mounted || token != _glyphLoadToken) {
      nextMask.dispose();
      return;
    }
    final old = _glyphMaskImage;
    setState(() => _glyphMaskImage = nextMask);
    if (old != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  Future<void> _handleStepEvent(
    TesbihStepEvent? event, {
    double intensity = 0.72,
  }) async {
    if (event == null) return;

    // A custom dhikr has its own target: reaching it is its "round".
    final total = event.roundCount * _physics.beadMode + event.beadCount;
    final targetReached = _dhikr.isCustom &&
        event.type != TesbihEventType.undone &&
        _dhikr.completesAt(total);

    switch (targetReached ? TesbihEventType.roundCompleted : event.type) {
      case TesbihEventType.beadCounted:
        unawaited(_audio.playBeadClick(_theme.id, intensity: intensity));
        break;
      case TesbihEventType.markerPassed:
        unawaited(_audio.playMarker(_theme.id, intensity: intensity));
        break;
      case TesbihEventType.roundCompleted:
        unawaited(_audio.playRoundComplete(_theme.id, intensity: intensity));
        break;
      case TesbihEventType.undone:
        unawaited(_audio.playUndo(_theme.id));
        break;
    }

    final key = StorageService.dateKey(DateTime.now());
    final updatedDaily = Map<String, int>.from(_dailyCounts);
    if (event.type == TesbihEventType.undone) {
      final cur = updatedDaily[key] ?? 0;
      if (cur > 0) updatedDaily[key] = cur - 1;
    } else {
      updatedDaily[key] = (updatedDaily[key] ?? 0) + 1;
    }

    final nowTs = DateTime.now();
    setState(() {
      _resetArmed = false;
      _dailyCounts = updatedDaily;
      _history = event.type == TesbihEventType.undone
          ? _history.undo(_dhikr.id, nowTs)
          : _history.record(
              _dhikr.id,
              nowTs,
              titleTr: _dhikr.titleTr,
              titleEn: _dhikr.titleEn,
            );
    });

    _scheduleZenFadeOnStep();

    unawaited(_pushWidgetSnapshot());

    if (_patinaEnabled && event.lifetimeCount == 225) {
      unawaited(_refreshStoneTexture());
    }

    if (targetReached && !_pocketMode) {
      _showToast(
        AppStrings(_language).customTargetReachedToast(
          _dhikr.title(_language),
          _dhikr.targetPerRound,
          _dhikr.cyclesDone(total),
        ),
        icon: Icons.auto_awesome_rounded,
      );
    } else if (event.type == TesbihEventType.roundCompleted &&
        !_dhikr.isCustom &&
        !_pocketMode) {
      final s = AppStrings(_language);
      final nextStage = _dhikr.id == 'tesbihat'
          ? TesbihatStage.forRound(event.roundCount).title(_language)
          : null;
      _showToast(
        s.roundCompletedToast(event.roundCount, nextStageTitle: nextStage),
        icon: Icons.auto_awesome_rounded,
      );
    }
  }

  void _onPanStart(DragStartDetails details) {
    _accumDx = 0.0;
    _accumDy = 0.0;
    _dragAxis = _DragAxis.undecided;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _accumDx += details.delta.dx;
    _accumDy += details.delta.dy;

    if (_dragAxis == _DragAxis.undecided) {
      if (_accumDx.abs() < 8.0 && _accumDy.abs() < 8.0) return;
      _dragAxis = (_accumDx.abs() > _accumDy.abs() * 1.1)
          ? _DragAxis.spin
          : _DragAxis.pull;
    }

    if (_dragAxis == _DragAxis.spin) {
      _physics.addSpinDelta(details.delta.dx * 0.011);
    } else {
      _physics.setDragProgress(_accumDy / _pixelsPerPull);
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_dragAxis == _DragAxis.spin) {
      _physics.addSpinDelta(0.0,
          velocity: details.velocity.pixelsPerSecond.dx * 0.008);
    } else if (_dragAxis == _DragAxis.pull) {
      final velY = details.velocity.pixelsPerSecond.dy;
      final intensity = (velY.abs() / 900.0).clamp(0.38, 1.0);
      final event = _physics.releaseDrag(pointerVelocityY: velY);
      unawaited(_handleStepEvent(event, intensity: intensity));
      if (_showcaseMode && event != null) {
        setState(() => _showcaseMode = false);
        _physics.setSpotlightMode(false);
      }
    }
    _dragAxis = _DragAxis.undecided;
    _accumDx = 0.0;
    _accumDy = 0.0;
  }

  void _onTapCanvas() {
    if (!_tapToCount) {
      _revealZenChrome();
      return;
    }
    if (_showcaseMode) {
      setState(() => _showcaseMode = false);
      _physics.setSpotlightMode(false);
    }
    _countStep();
  }

  /// Counts one bead. While the saved state is still loading the physics is a
  /// throwaway placeholder, so the step is remembered and replayed on the real
  /// counter right after boot instead of being silently lost.
  void _countStep() {
    if (_initializing) {
      if (_bootTaps < 33) _bootTaps++;
      return;
    }
    unawaited(_handleStepEvent(_physics.stepForward()));
  }

  void _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      if (_pocketMode) {
        _exitPocketMode();
        return;
      }
    }
    final isSpace = key == LogicalKeyboardKey.space;
    final isVolumeOrArrow = _volumeKeyCountEnabled &&
        (key == LogicalKeyboardKey.audioVolumeUp ||
            key == LogicalKeyboardKey.audioVolumeDown ||
            key == LogicalKeyboardKey.arrowDown);
    if (isSpace || isVolumeOrArrow) {
      if (_showcaseMode) {
        setState(() => _showcaseMode = false);
        _physics.setSpotlightMode(false);
      }
      _countStep();
    }
  }

  Future<void> _selectTheme(TesbihTheme next) async {
    final prevTheme = _theme;
    var nextEng = _engraving;
    if (next.id == 'saf_altin') {
      nextEng = _engraving.copyWith(metal: EngravingMetal.gold24k);
    } else if (_engraving.metal == prevTheme.defaultMetal) {
      nextEng = _engraving.copyWith(metal: next.defaultMetal);
    }
    setState(() {
      _theme = next;
      _tasselStyle = next.defaultTasselStyle;
      _engraving = nextEng;
      _physics.setMaterialWeight(TesbihPhysics.materialWeightFor(next.id));
    });
    await _storage.saveTheme(next.id);
    await _storage.saveTassel(_tasselStyle, _tasselTip);
    await _storage.saveEngraving(nextEng);
    unawaited(_audio.preloadTheme(next.id));
    await _refreshStoneTexture();
    unawaited(_pushWidgetSnapshot());
  }

  Future<void> _selectAltinSaltanat() async {
    final goldTheme = TesbihTheme.byId('saf_altin');
    final nextEng = _engraving.copyWith(metal: EngravingMetal.gold24k);
    const nextBackdrop = StudioBackdrop.emerald;
    const nextCut = BeadCutStyle.uzunKesim;
    const nextTassel = TasselStyle.goldSystem;

    setState(() {
      _theme = goldTheme;
      _cutStyle = nextCut;
      _tasselStyle = nextTassel;
      _engraving = nextEng;
      _backdrop = nextBackdrop;
      _physics.setMaterialWeight(TesbihPhysics.materialWeightFor(goldTheme.id));
    });

    final cachedBg = _engraver.cachedBackdropTexture(nextBackdrop);
    if (cachedBg != null) {
      _backdropLoadToken++;
      setState(() => _backdropImage = cachedBg);
    } else {
      final token = ++_backdropLoadToken;
      final bgImg = await _engraver.loadBackdropTexture(nextBackdrop);
      if (mounted && token == _backdropLoadToken) {
        setState(() => _backdropImage = bgImg);
      }
    }

    await _storage.saveTheme(goldTheme.id);
    await _storage.saveTassel(nextTassel, _tasselTip);
    await _storage.saveEngraving(nextEng);
    await _storage.saveCraftVisuals(
      atmosphere: _atmosphere,
      backdrop: nextBackdrop,
      cordColor: _cordColor,
      cutStyle: nextCut,
      beadSize: _beadSize,
      inlayEnabled: _inlayEnabled,
    );
    unawaited(_audio.preloadTheme(goldTheme.id));
    await _refreshStoneTexture();
    unawaited(_pushWidgetSnapshot());
    if (mounted) {
      _showToast(
        _language == AppLanguage.tr ? 'Altın Saltanat hazır' : 'Golden Reign ready',
        icon: Icons.auto_awesome_rounded,
      );
    }
  }

  /// Applies a saved favorite look in one go and persists it.
  Future<void> _applyFavorite(FavoriteDesign fav) async {
    final theme = TesbihTheme.byId(fav.themeId);
    final nextEng =
        _engraving.copyWith(metal: fav.metal, shape: fav.imameShape);
    setState(() {
      _theme = theme;
      _tasselStyle = fav.tasselStyle;
      _tasselTip = fav.tasselTip;
      _engraving = nextEng;
      _beadSize = fav.beadSize;
      // The bead round (33/99) is how the user counts, not part of the look:
      // applying a favorite must never change the mode or the count.
      _physics.setMaterialWeight(TesbihPhysics.materialWeightFor(theme.id));
    });
    unawaited(_selectCraftVisuals(
      fav.atmosphere,
      fav.backdrop,
      fav.cordColor,
      fav.cut,
      fav.inlay,
    ).then((_) => _storage.saveCraftVisuals(
          atmosphere: fav.atmosphere,
          backdrop: fav.backdrop,
          cordColor: fav.cordColor,
          cutStyle: fav.cut,
          beadSize: fav.beadSize,
          inlayEnabled: fav.inlay,
        )));
    await _storage.saveTheme(theme.id);
    await _storage.saveTassel(fav.tasselStyle, fav.tasselTip);
    await _storage.saveEngraving(nextEng);
    unawaited(_audio.preloadTheme(theme.id));
    await _refreshStoneTexture();
    unawaited(_pushWidgetSnapshot());
  }

  Future<void> _selectBeadSize(BeadSizeOption size) async {
    if (_beadSize == size) return;
    setState(() => _beadSize = size);
    await _storage.saveCraftVisuals(
      atmosphere: _atmosphere,
      backdrop: _backdrop,
      cordColor: _cordColor,
      cutStyle: _cutStyle,
      beadSize: size,
      inlayEnabled: _inlayEnabled,
    );
  }

  Future<void> _selectBeadMode(int mode) async {
    if (_physics.beadMode == mode) return;
    setState(() => _physics.setBeadMode(mode));
    await _storage.saveBeadMode(mode);
    await _pushWidgetSnapshot();
  }

  Future<void> _selectTassel(TasselStyle style, TasselTip tip) async {
    setState(() {
      _tasselStyle = style;
      _tasselTip = tip;
    });
    await _storage.saveTassel(style, tip);
  }

  Future<void> _selectCraftVisuals(
    StudioAtmosphere atmosphere,
    StudioBackdrop backdrop,
    CordColorOption cordColor,
    BeadCutStyle cutStyle,
    bool inlayEnabled,
  ) async {
    final assetPath = ImameEngraver.backdropAssetPath(backdrop);
    if (assetPath == null) {
      _backdropLoadToken++;
      setState(() {
        _atmosphere = atmosphere;
        _backdrop = backdrop;
        _backdropImage = null;
        _cordColor = cordColor;
        _cutStyle = cutStyle;
        _inlayEnabled = inlayEnabled;
      });
    } else {
      final cached = _engraver.cachedBackdropTexture(backdrop);
      if (cached != null) {
        _backdropLoadToken++;
        setState(() {
          _atmosphere = atmosphere;
          _backdrop = backdrop;
          _backdropImage = cached;
          _cordColor = cordColor;
          _cutStyle = cutStyle;
          _inlayEnabled = inlayEnabled;
        });
      } else {
        setState(() {
          _atmosphere = atmosphere;
          _cordColor = cordColor;
          _cutStyle = cutStyle;
          _inlayEnabled = inlayEnabled;
        });
        final token = ++_backdropLoadToken;
        final img = await _engraver.loadBackdropTexture(backdrop);
        if (mounted && token == _backdropLoadToken) {
          setState(() {
            _backdrop = backdrop;
            _backdropImage = img;
          });
        }
      }
    }
    await _storage.saveCraftVisuals(
      atmosphere: atmosphere,
      backdrop: backdrop,
      cordColor: cordColor,
      cutStyle: cutStyle,
      inlayEnabled: inlayEnabled,
    );
  }

  void _enterShowcase() {
    _revealZenChrome();
    setState(() => _showcaseMode = true);
    _physics.setSpotlightMode(true, sheetOpen: false);
  }

  void _exitShowcase() {
    _revealZenChrome();
    setState(() => _showcaseMode = false);
    _physics.setSpotlightMode(false);
  }

  Future<void> _openStudioSheet() async {
    if (_studioRailOpen) return;
    _revealZenChrome();
    _zenIdleTimer?.cancel();
    final prevShowcase = _showcaseMode;
    setState(() {
      _studioRailOpen = true;
      _tasselTabFocused = false;
      _quickActive = QuickBarTab.studio;
    });
    // Lift the strand into the upper half so it stays visible above the sheet.
    _physics.setSpotlightMode(prevShowcase, sheetOpen: true);

    await ImameSheetTheme.showFrostedModalSheet<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.10),
      builder: (sheetContext) => StudioRail(
        layout: StudioRailLayout.sheet,
        width: MediaQuery.sizeOf(sheetContext).width,
        strings: AppStrings(_language),
        currentTheme: _theme,
        beadMode: _physics.beadMode,
        tasselStyle: _tasselStyle,
        tasselTip: _tasselTip,
        atmosphere: _atmosphere,
        backdrop: _backdrop,
        cordColor: _cordColor,
        cutStyle: _cutStyle,
        beadSize: _beadSize,
        inlayEnabled: _inlayEnabled,
        imameShape: _engraving.shape,
        onSelectTheme: (next) => unawaited(_selectTheme(next)),
        onSelectBeadMode: (m) => unawaited(_selectBeadMode(m)),
        onSelectTassel: (st, tp) => unawaited(_selectTassel(st, tp)),
        onSelectCraftVisuals: (atm, bg, cc, cut, inlay) =>
            unawaited(_selectCraftVisuals(atm, bg, cc, cut, inlay)),
        onSelectBeadSize: (sz) => unawaited(_selectBeadSize(sz)),
        onSelectImameShape: (sh) {
          final next = _engraving.copyWith(shape: sh);
          setState(() => _engraving = next);
          unawaited(_storage.saveEngraving(next));
        },
        onSelectAltinSaltanat: () => unawaited(_selectAltinSaltanat()),
        previews: _previews,
        favorites: _favorites,
        engravingMetal: _engraving.metal,
        onFavoritesChanged: (list) {
          _favorites = list;
          unawaited(_storage.saveFavorites(list));
        },
        onApplyFavorite: (fav) => unawaited(_applyFavorite(fav)),
        onTabChanged: _handleStudioRailTabChanged,
        onInspectClosely: () {
          _pendingShowcase = true;
          Navigator.of(sheetContext).pop();
        },
        onOpenImame: () {
          _pendingImameSheet = true;
          Navigator.of(sheetContext).pop();
        },
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );

    if (!mounted) return;
    setState(() {
      _studioRailOpen = false;
      _tasselTabFocused = false;
      _quickActive = QuickBarTab.zikir;
    });
    if (_pendingShowcase) {
      _pendingShowcase = false;
      _enterShowcase();
      return;
    }
    _physics.setSpotlightMode(_showcaseMode, sheetOpen: false);
    if (_pendingImameSheet) {
      _pendingImameSheet = false;
      await _openEngravingSheet();
    }
  }

  void _handleStudioRailTabChanged(StudioRailTab tab) {
    if (tab == StudioRailTab.tassel) {
      _tasselTabFocused = true;
      _physics.setSpotlightMode(true, sheetOpen: true);
    } else if (_tasselTabFocused) {
      _tasselTabFocused = false;
      _physics.setSpotlightMode(_showcaseMode, sheetOpen: true);
    }
  }

  Future<T?> _presentSheet<T>({
    required WidgetBuilder builder,
    Color? barrierColor,
    bool scaleBackdrop = true,
    QuickBarTab? tab,
  }) async {
    if (scaleBackdrop || tab != null) {
      setState(() {
        if (scaleBackdrop) _scaledSheetDepth++;
        if (tab != null) _quickActive = tab;
      });
    }
    try {
      return await ImameSheetTheme.showFrostedModalSheet<T>(
        context: context,
        builder: builder,
        barrierColor: barrierColor,
      );
    } finally {
      if ((scaleBackdrop || tab != null) && mounted) {
        setState(() {
          if (scaleBackdrop) {
            _scaledSheetDepth = (_scaledSheetDepth - 1).clamp(0, 99);
          }
          if (tab != null) _quickActive = QuickBarTab.zikir;
        });
      }
    }
  }

  void _showToast(
    String message, {
    IconData? icon,
    ImameToastTone tone = ImameToastTone.accent,
  }) {
    if (!mounted || _pocketMode) return;
    ImameToast.show(
      context,
      message: message,
      accentColor: ImameSheetTheme.softAccent(_theme),
      icon: icon,
      tone: tone,
    );
  }

  Future<void> _openEngravingSheet() async {
    _revealZenChrome();
    final prevShowcase = _showcaseMode;
    _physics.setSpotlightMode(true, sheetOpen: true);

    await _presentSheet<void>(
      scaleBackdrop: false,
      barrierColor: Colors.black.withValues(alpha: 0.10),
      builder: (_) => EngravingSheet(
        strings: AppStrings(_language),
        theme: _theme,
        initialConfig: _engraving,
        onChanged: (cfg) {
          setState(() => _engraving = cfg);
          unawaited(_storage.saveEngraving(cfg));
          unawaited(_refreshGlyphMask(cfg));
        },
      ),
    );

    _physics.setSpotlightMode(prevShowcase, sheetOpen: false);
  }

  Future<void> _startTesbihatBeadsStage(int stageIndex) async {
    final fatima = DhikrItem.defaults.first;
    final targetIndex = stageIndex.clamp(0, 2);
    final keepSameStage = _dhikr.id == fatima.id &&
        _physics.beadMode == 33 &&
        (_physics.round % 3) == targetIndex;

    final nextRound = keepSameStage
        ? _physics.round
        : (_physics.round ~/ 3) * 3 + targetIndex;
    final nextCount = keepSameStage ? _physics.count : 0;

    if (!keepSameStage) {
      _physics = TesbihPhysics(
        beadMode: 33,
        initialCount: nextCount,
        initialRound: nextRound,
        initialLifetimeCount: _physics.lifetimeCount,
      );
    }

    setState(() {
      _dhikr = fatima;
      _resetArmed = false;
    });
    await _storage.saveDhikr(fatima.id);
    await _storage.saveBeadMode(33);
    await _pushWidgetSnapshot();
    final stage = TesbihatStage.forRound(nextRound);
    _showToast(
      AppStrings(_language).tesbihatStageToast(stage.title(_language)),
      icon: Icons.blur_circular_rounded,
    );
  }

  Future<void> _openTesbihatGuide() async {
    _revealZenChrome();
    await _presentSheet<void>(
      builder: (_) => TesbihatGuideSheet(
        strings: AppStrings(_language),
        theme: _theme,
        initialStepIndex: _guideStepIndex,
        currentCount: _physics.count,
        currentRound: _physics.round,
        isTesbihatActive: _dhikr.id == 'tesbihat',
        onStepChanged: (idx) => _guideStepIndex = idx,
        onStartBeadsStage: (stage) => unawaited(_startTesbihatBeadsStage(stage)),
      ),
    );
  }

  Future<void> _openDhikrPicker() async {
    _revealZenChrome();
    await _presentSheet<void>(
      tab: QuickBarTab.zikir,
      builder: (_) => DhikrPickerSheet(
        strings: AppStrings(_language),
        theme: _theme,
        currentDhikr: _dhikr,
        customDhikrs: _customDhikrs,
        onOpenTesbihatGuide: _openTesbihatGuide,
        onSelect: (item) {
          setState(() => _dhikr = item);
          unawaited(_storage.saveDhikr(item.id));
          unawaited(_pushWidgetSnapshot());
        },
        onAddCustom: (item) {
          setState(() => _customDhikrs = [..._customDhikrs, item]);
          unawaited(_storage.saveCustomDhikrs(_customDhikrs));
          _showToast(
            AppStrings(_language).customDhikrAddedToast(item.title(_language)),
            icon: Icons.check_rounded,
          );
        },
        onDeleteCustom: (item) {
          setState(() {
            _customDhikrs =
                _customDhikrs.where((e) => e.id != item.id).toList();
            if (_dhikr.id == item.id) {
              _dhikr = DhikrItem.defaults.first;
              unawaited(_storage.saveDhikr(_dhikr.id));
            }
          });
          unawaited(_storage.saveCustomDhikrs(_customDhikrs));
          unawaited(_pushWidgetSnapshot());
        },
      ),
    );
  }

  void _enterPocketMode() {
    ImameToast.dismiss(immediate: true);
    _zenIdleTimer?.cancel();
    setState(() => _pocketMode = true);
  }

  void _exitPocketMode() {
    if (!_pocketMode) return;
    setState(() => _pocketMode = false);
  }

  /// Synchronously swaps every in-memory value for the restored backup.
  void _adoptRestoredState(TesbihSavedState saved) {
    final theme = TesbihTheme.byId(saved.themeId);
    final dhikr = DhikrItem.resolve(saved.dhikrId, saved.customDhikrs);
    _audio.soundEnabled = saved.soundEnabled;
    _audio.hapticsEnabled = saved.hapticsEnabled;
    unawaited(_audio.preloadTheme(theme.id));
    _tilt.setEnabled(saved.tiltLightEnabled);

    _physics = TesbihPhysics(
      beadMode: saved.beadMode,
      initialCount: saved.beadCount,
      initialRound: saved.roundCount,
      initialLifetimeCount: saved.lifetimeCount,
    )..setMaterialWeight(TesbihPhysics.materialWeightFor(theme.id));
    if (_studioRailOpen) {
      _physics.setSpotlightMode(_showcaseMode, sheetOpen: true);
    }

    setState(() {
      _theme = theme;
      _dhikr = dhikr;
      _customDhikrs = saved.customDhikrs;
      _engraving = saved.engraving;
      _tasselStyle = saved.tasselStyle;
      _tasselTip = saved.tasselTip;
      _atmosphere = saved.atmosphere;
      _backdrop = saved.backdrop;
      _cordColor = saved.cordColor;
      _cutStyle = saved.cutStyle;
      _beadSize = saved.beadSize;
      _inlayEnabled = saved.inlayEnabled;
      _language = saved.language;
      _tapToCount = saved.tapToCountEnabled;
      _patinaEnabled = saved.patinaEnabled;
      _zenModeEnabled = saved.zenModeEnabled;
      _tiltLightEnabled = saved.tiltLightEnabled;
      _volumeKeyCountEnabled = saved.volumeKeyCountEnabled;
      _dailyCounts = Map<String, int>.from(saved.dailyCounts);
      _history = saved.history;
      _favorites = saved.favorites;
      _resetArmed = false;
    });
  }

  /// Reloads the textures that depend on the restored look.
  Future<void> _reloadRestoredAssets(TesbihSavedState saved) async {
    final theme = TesbihTheme.byId(saved.themeId);
    final patina = _physics.patinaProgress(enabled: saved.patinaEnabled);
    final stoneToken = ++_stoneLoadToken;
    final glyphToken = ++_glyphLoadToken;
    final backdropToken = ++_backdropLoadToken;
    final nextStone =
        await _engraver.loadStoneTexture(theme.id, agedPatina: patina >= 0.45);
    if (!mounted || stoneToken != _stoneLoadToken) return;
    final nextMask = await _engraver.renderGlyphMask(saved.engraving);
    if (!mounted ||
        stoneToken != _stoneLoadToken ||
        glyphToken != _glyphLoadToken) {
      nextMask.dispose();
      return;
    }
    final nextBg = await _engraver.loadBackdropTexture(saved.backdrop);
    if (!mounted ||
        stoneToken != _stoneLoadToken ||
        glyphToken != _glyphLoadToken) {
      nextMask.dispose();
      return;
    }
    final oldMask = _glyphMaskImage;
    setState(() {
      _stoneImage = nextStone;
      _glyphMaskImage = nextMask;
      if (backdropToken == _backdropLoadToken) {
        _backdropImage = nextBg;
      }
    });
    if (oldMask != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) => oldMask.dispose());
    }
  }

  Future<void> _openStatsSheet() async {
    _revealZenChrome();
    await _presentSheet<void>(
      tab: QuickBarTab.stats,
      builder: (_) => StatsSheet(
        strings: AppStrings(_language),
        theme: _theme,
        dailyCounts: _dailyCounts,
        history: _history,
        customDhikrs: _customDhikrs,
        lifetimeCount: _physics.lifetimeCount,
        patinaEnabled: _patinaEnabled,
      ),
    );
  }

  Future<void> _openSettings() async {
    _revealZenChrome();
    final prevPatina = _patinaEnabled;
    await _presentSheet<void>(
      tab: QuickBarTab.settings,
      builder: (_) => SettingsSheet(
        strings: AppStrings(_language),
        theme: _theme,
        soundEnabled: _audio.soundEnabled,
        hapticsEnabled: _audio.hapticsEnabled,
        tapToCountEnabled: _tapToCount,
        patinaEnabled: _patinaEnabled,
        zenModeEnabled: _zenModeEnabled,
        tiltLightEnabled: _tiltLightEnabled,
        volumeKeyCountEnabled: _volumeKeyCountEnabled,
        lifetimeCount: _physics.lifetimeCount,
        dailyCounts: _dailyCounts,
        onExportBackup: _storage.exportBackupJson,
        onImportBackup: (raw) async {
          try {
            // Runs on the counter write queue; in-memory state is replaced
            // inside it, so no pending tap can write the old data back.
            final restored = await _sync.importBackup(
              raw,
              adopt: (saved) {
                if (mounted) _adoptRestoredState(saved);
              },
            );
            if (!mounted) return false;
            unawaited(_pushWidgetSnapshot());
            unawaited(_reloadRestoredAssets(restored));
            return true;
          } catch (_) {
            return false;
          }
        },
        onBackupFeedback: (msg, {isError = false}) => _showToast(
          msg,
          icon: isError ? Icons.error_outline_rounded : Icons.check_rounded,
          tone: isError ? ImameToastTone.error : ImameToastTone.accent,
        ),
        onChanged: ({
          required language,
          required soundEnabled,
          required hapticsEnabled,
          required tapToCountEnabled,
          required patinaEnabled,
          required zenModeEnabled,
          required tiltLightEnabled,
          required volumeKeyCountEnabled,
        }) {
          _tilt.setEnabled(tiltLightEnabled);
          setState(() {
            _language = language;
            _audio.soundEnabled = soundEnabled;
            _audio.hapticsEnabled = hapticsEnabled;
            _tapToCount = tapToCountEnabled;
            _patinaEnabled = patinaEnabled;
            _zenModeEnabled = zenModeEnabled;
            _tiltLightEnabled = tiltLightEnabled;
            _volumeKeyCountEnabled = volumeKeyCountEnabled;
            if (!zenModeEnabled) _zenHidden = false;
          });
          unawaited(_storage.savePreferences(
            soundEnabled: soundEnabled,
            hapticsEnabled: hapticsEnabled,
            tapToCountEnabled: tapToCountEnabled,
            patinaEnabled: patinaEnabled,
            language: language,
            zenModeEnabled: zenModeEnabled,
            tiltLightEnabled: tiltLightEnabled,
            volumeKeyCountEnabled: volumeKeyCountEnabled,
          ));
          unawaited(_pushWidgetSnapshot());
        },
      ),
    );
    if (prevPatina != _patinaEnabled) {
      await _refreshStoneTexture();
    }
  }

  void _handleUndoTap() {
    _revealZenChrome();
    final event = _physics.undoOne();
    if (event == null) return;
    unawaited(_handleStepEvent(event));
  }

  void _handleResetTap() {
    _revealZenChrome();
    if (_physics.count == 0 && _physics.round == 0) return;
    if (!_resetArmed) {
      setState(() => _resetArmed = true);
      _resetArmTimer?.cancel();
      _resetArmTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _resetArmed = false);
      });
      return;
    }
    _resetArmTimer?.cancel();
    setState(() {
      _resetArmed = false;
      _physics.reset();
    });
    unawaited(_pushWidgetSnapshot());
    _showToast(
      AppStrings(_language).counterResetToast,
      icon: Icons.refresh_rounded,
      tone: ImameToastTone.neutral,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _theme;
    final s = AppStrings(_language);
    final totalSessionCount =
        _physics.round * _physics.beadMode + _physics.count;
    final ready =
        _shaders != null && _stoneImage != null && _glyphMaskImage != null;

    final isFatima = _dhikr.id == 'tesbihat';
    final fatimaStage = TesbihatStage.forRound(_physics.round);
    final headerArabic = isFatima ? fatimaStage.arabic : _dhikr.arabic;
    final headerTitle = isFatima
        ? '${fatimaStage.title(_language).toUpperCase()}  ·  ${fatimaStage.stageNumber}/3'
        : _dhikr.title(_language).toUpperCase();
    final headerName = isFatima
        ? fatimaStage.title(_language).toUpperCase()
        : _dhikr.title(_language).toUpperCase();
    final headerBadge = isFatima ? '${fatimaStage.stageNumber}/3' : null;
    final chromeOpacity = _zenHidden ? 0.0 : 1.0;
    final topHudOpacity = _zenHidden ? 0.0 : 1.0;
    final dockHidden = _zenHidden;
    final softAccent = ImameSheetTheme.softAccent(t);
    final brightHeaderAccent =
        Color.lerp(softAccent, const Color(0xFFFFF2D6), 0.42)!;

    Widget counterActions() {
      final canAct = _physics.count > 0 || _physics.round > 0;
      return ImameCounterActions(
        strings: s,
        accentColor: softAccent,
        canUndo: canAct,
        canReset: canAct,
        resetArmed: _resetArmed,
        total: _physics.round * _physics.beadMode + _physics.count,
        hintVisible: !_zenHidden,
        onUndo: _handleUndoTap,
        onReset: _handleResetTap,
      );
    }
    final showIdleHint =
        (_physics.count == 0 && _physics.round == 0) || _showcaseMode;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return MouseRegion(
            onHover: (event) {
              if (!_tiltLightEnabled) return;
              final w = constraints.maxWidth <= 0 ? 1.0 : constraints.maxWidth;
              final h = constraints.maxHeight <= 0 ? 1.0 : constraints.maxHeight;
              _tilt.setPointerNormalized(
                ((event.localPosition.dx / w) - 0.5) * 2.0,
                ((event.localPosition.dy / h) - 0.5) * 2.0,
              );
            },
            onExit: (_) => _tilt.setPointerNormalized(0.0, 0.0),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedScale(
                    scale: _backdropScaled ? 0.962 : 1.0,
                    duration: const Duration(milliseconds: 340),
                    curve: ImameSheetTheme.drawerCurve,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 340),
                      curve: ImameSheetTheme.drawerCurve,
                      clipBehavior:
                          _backdropScaled ? Clip.antiAlias : Clip.none,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          _backdropScaled ? 20.0 : 0.0,
                        ),
                      ),
                      child: Stack(
                        children: [
                          if (ready && !_pocketMode)
                  Positioned.fill(
                    child: TasbeehCanvas(
                        shaders: _shaders!,
                        physics: _physics,
                        repaint: _paintTick,
                        theme: t,
                        engraving: _engraving,
                        tasselStyle: _tasselStyle,
                        tasselTip: _tasselTip,
                        atmosphere: _atmosphere,
                        backdrop: _backdrop,
                        cordColor: _cordColor,
                        cutStyle: _cutStyle,
                        beadSize: _beadSize,
                        inlayEnabled: _inlayEnabled,
                        tilt: _tilt,
                        patinaLevel:
                            _physics.patinaProgress(enabled: _patinaEnabled),
                        stoneImage: _stoneImage!,
                        glyphMaskImage: _glyphMaskImage!,
                        backdropImage: _backdropImage,
                      ),
                  ),

                // Soft frameless edge scrims so editorial typography stays legible over artful backdrops
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 152,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xA8050608),
                            Color(0x00050608),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 128,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Color(0x94050608),
                            Color(0x00050608),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _onTapCanvas,
                    onPanStart: _onPanStart,
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                  ),
                ),

                if (_initializing)
                  // The loader sits on top of the counting surface; it must not
                  // absorb the first taps (they are buffered, see _countStep).
                  IgnorePointer(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.6,
                              color: t.inkAccent,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            s.loadingLabel,
                            style: TextStyle(
                              fontFamily: 'Marcellus',
                              fontSize: 11,
                              letterSpacing: 2.4,
                              color: t.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_initError != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Shader: $_initError',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 13),
                      ),
                    ),
                  ),

                // Top HUD: dhikr title + quick orbs on the left, counter ring
                // with Geri Al / Sıfırla on the right (the centre corridor stays
                // open for the tasbeeh strand).
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) => _revealZenChrome(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: AnimatedOpacity(
                                    opacity: topHudOpacity,
                                    duration:
                                        const Duration(milliseconds: 280),
                                    child: IgnorePointer(
                                      ignoring: _zenHidden,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: _openDhikrPicker,
                                            child: AnimatedSwitcher(
                                              duration: const Duration(
                                                  milliseconds: 280),
                                              child: Column(
                                                key: ValueKey<String>(
                                                    headerTitle),
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize:
                                                    MainAxisSize.min,
                                                children: [
                                                  if (headerArabic.isNotEmpty)
                                                    Text(
                                                      headerArabic,
                                                      textDirection:
                                                          TextDirection.rtl,
                                                      maxLines: 1,
                                                      overflow: TextOverflow
                                                          .ellipsis,
                                                      style: const TextStyle(
                                                        fontFamily: 'Amiri',
                                                        fontSize: 26,
                                                        height: 1.12,
                                                        color:
                                                            Color(0xFFFFFDF8),
                                                        shadows: [
                                                          Shadow(
                                                            color: Color(
                                                                0xD9000000),
                                                            blurRadius: 12,
                                                            offset:
                                                                Offset(0, 2),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  const SizedBox(height: 3),
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Flexible(
                                                        child: FitTitle(
                                                          text: headerName,
                                                          color:
                                                              brightHeaderAccent,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Icon(
                                                        Icons
                                                            .keyboard_arrow_down,
                                                        size: 16,
                                                        color:
                                                            brightHeaderAccent,
                                                      ),
                                                      if (headerBadge != null) ...[
                                                        const SizedBox(width: 6),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 6,
                                                                  vertical: 1),
                                                          decoration:
                                                              BoxDecoration(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(8),
                                                            border: Border.all(
                                                              color: brightHeaderAccent
                                                                  .withValues(
                                                                      alpha:
                                                                          0.5),
                                                              width: 0.7,
                                                            ),
                                                          ),
                                                          child: Text(
                                                            headerBadge,
                                                            style: TextStyle(
                                                              fontFamily:
                                                                  'Marcellus',
                                                              fontSize: 9.5,
                                                              color:
                                                                  brightHeaderAccent,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: _showcaseMode
                                                ? [
                                                    _WhisperOrbButton(
                                                      icon: Icons.close_rounded,
                                                      size: 34,
                                                      tooltip:
                                                          s.exitShowcaseTooltip,
                                                      accentColor: softAccent,
                                                      onTap: _exitShowcase,
                                                    ),
                                                  ]
                                                : [
                                                    _WhisperOrbButton(
                                                      icon: Icons
                                                          .visibility_off_outlined,
                                                      size: 34,
                                                      tooltip:
                                                          s.pocketModeTooltip,
                                                      accentColor: softAccent,
                                                      onTap: _enterPocketMode,
                                                    ),
                                                    const SizedBox(height: 8),
                                                    counterActions(),
                                                  ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  AnimatedOpacity(
                                    opacity: _zenHidden ? 0.38 : 1.0,
                                    duration:
                                        const Duration(milliseconds: 340),
                                    child: NefesRing(
                                      size: 120,
                                      count: _dhikr.isCustom
                                          ? _dhikr.cycleProgress(
                                              totalSessionCount)
                                          : _physics.count,
                                      beadMode: _dhikr.isCustom
                                          ? _dhikr.targetPerRound
                                          : _physics.beadMode,
                                      round: _dhikr.isCustom
                                          ? _dhikr.cyclesDone(
                                              totalSessionCount)
                                          : _physics.round,
                                      roundUnit: s.roundUnit,
                                      accentColor: softAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Quick-access bar: always visible, hidden only by zen mode.
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SafeArea(
                    top: false,
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) => _revealZenChrome(),
                      child: AnimatedOpacity(
                        opacity: dockHidden ? 0.0 : chromeOpacity,
                        duration: const Duration(milliseconds: 280),
                        child: IgnorePointer(
                          ignoring: dockHidden,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedOpacity(
                                  opacity: showIdleHint ? 0.46 : 0.0,
                                  duration: const Duration(milliseconds: 320),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Text(
                                      _showcaseMode ? s.hintClose : s.hintFull3D,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Marcellus',
                                        fontSize: 9.0,
                                        letterSpacing: 1.4,
                                        color: _mutedInk,
                                      ),
                                    ),
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 520),
                                  child: ImameQuickBar(
                                    strings: s,
                                    accentColor: softAccent,
                                    active: _quickActive,
                                    onZikir: _openDhikrPicker,
                                    onStudio: _openStudioSheet,
                                    onStats: _openStatsSheet,
                                    onSettings: _openSettings,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                        ],
                      ),
                    ),
                  ),
                ),

                if (_pocketMode)
                  Positioned.fill(
                    child: PocketModeOverlay(
                      count: _physics.count,
                      beadMode: _physics.beadMode,
                      round: _physics.round,
                      roundUnit: s.roundUnit,
                      title: headerTitle,
                      hintTap: s.pocketHintTap,
                      hintExit: s.pocketHintExit,
                      onCountTap: () =>
                          unawaited(_handleStepEvent(_physics.stepForward())),
                      onExit: _exitPocketMode,
                    ),
                  ),
              ],
            ),
            );
          },
        ),
      ),
    );
  }
}

class _WhisperOrbButton extends StatelessWidget {
  const _WhisperOrbButton({
    required this.icon,
    required this.size,
    required this.tooltip,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final double size;
  final String tooltip;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const fg = Color(0xD9F3EDE3);

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x780B0D11),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 0.8,
                ),
              ),
              child: Icon(icon, size: size * 0.45, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
