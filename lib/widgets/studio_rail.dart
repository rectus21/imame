import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/engraving_config.dart';
import '../models/tesbih_theme.dart';
import '../services/imame_engraver.dart';

enum StudioRailTab { stone, cut, cord, backdrop, light, tassel }

/// Sleek right-side translucent studio rail for live customization (Option 2)
/// while keeping the full vertical tasbeeh strand shifted cleanly to the left.
class StudioRail extends StatefulWidget {
  const StudioRail({
    super.key,
    required this.width,
    required this.strings,
    required this.currentTheme,
    required this.beadMode,
    required this.tasselStyle,
    required this.tasselTip,
    required this.atmosphere,
    required this.backdrop,
    required this.cordColor,
    required this.cutStyle,
    this.beadSize = BeadSizeOption.medium,
    required this.inlayEnabled,
    this.imameShape = ImameShape.classic,
    required this.onSelectTheme,
    required this.onSelectBeadMode,
    required this.onSelectTassel,
    required this.onSelectCraftVisuals,
    this.onSelectBeadSize,
    this.onSelectImameShape,
    this.onSelectAltinSaltanat,
    required this.onTabChanged,
    required this.onClose,
  });

  final double width;
  final AppStrings strings;
  final TesbihTheme currentTheme;
  final int beadMode;
  final TasselStyle tasselStyle;
  final TasselTip tasselTip;
  final StudioAtmosphere atmosphere;
  final StudioBackdrop backdrop;
  final CordColorOption cordColor;
  final BeadCutStyle cutStyle;
  final BeadSizeOption beadSize;
  final bool inlayEnabled;
  final ImameShape imameShape;
  final ValueChanged<TesbihTheme> onSelectTheme;
  final ValueChanged<int> onSelectBeadMode;
  final void Function(TasselStyle style, TasselTip tip) onSelectTassel;
  final void Function(
    StudioAtmosphere atmosphere,
    StudioBackdrop backdrop,
    CordColorOption cordColor,
    BeadCutStyle cutStyle,
    bool inlayEnabled,
  ) onSelectCraftVisuals;
  final ValueChanged<BeadSizeOption>? onSelectBeadSize;
  final ValueChanged<ImameShape>? onSelectImameShape;
  final VoidCallback? onSelectAltinSaltanat;
  final ValueChanged<StudioRailTab> onTabChanged;
  final VoidCallback onClose;

  @override
  State<StudioRail> createState() => _StudioRailState();
}

class _StudioRailState extends State<StudioRail> {
  StudioRailTab _tab = StudioRailTab.stone;
  late TesbihTheme _theme;
  late int _beadMode;
  late TasselStyle _style;
  late TasselTip _tip;
  late StudioAtmosphere _atmosphere;
  late StudioBackdrop _backdrop;
  late CordColorOption _cordColor;
  late BeadCutStyle _cut;
  late BeadSizeOption _beadSize;
  late bool _inlay;
  late ImameShape _imameShape;

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void didUpdateWidget(covariant StudioRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentTheme.id != widget.currentTheme.id ||
        oldWidget.beadMode != widget.beadMode ||
        oldWidget.tasselStyle != widget.tasselStyle ||
        oldWidget.tasselTip != widget.tasselTip ||
        oldWidget.atmosphere != widget.atmosphere ||
        oldWidget.backdrop != widget.backdrop ||
        oldWidget.cordColor != widget.cordColor ||
        oldWidget.cutStyle != widget.cutStyle ||
        oldWidget.beadSize != widget.beadSize ||
        oldWidget.inlayEnabled != widget.inlayEnabled ||
        oldWidget.imameShape != widget.imameShape) {
      _syncFromWidget();
    }
  }

  void _syncFromWidget() {
    _theme = widget.currentTheme;
    _beadMode = widget.beadMode;
    _style = widget.tasselStyle;
    _tip = widget.tasselTip;
    _atmosphere = widget.atmosphere;
    _backdrop = widget.backdrop;
    _cordColor = widget.cordColor;
    _cut = widget.cutStyle;
    _beadSize = widget.beadSize;
    _inlay = widget.inlayEnabled;
    _imameShape = widget.imameShape;
  }

  void _emitCraft() {
    widget.onSelectCraftVisuals(
      _atmosphere,
      _backdrop,
      _cordColor,
      _cut,
      _inlay,
    );
  }

  void _selectTab(StudioRailTab next) {
    if (_tab == next) return;
    setState(() => _tab = next);
    widget.onTabChanged(next);
  }

  String _tabTitle(AppStrings s, StudioRailTab tab) {
    switch (tab) {
      case StudioRailTab.stone:
        return s.railTabStone;
      case StudioRailTab.cut:
        return s.railTabCut;
      case StudioRailTab.cord:
        return s.railTabCord;
      case StudioRailTab.backdrop:
        return s.railTabBackdrop;
      case StudioRailTab.light:
        return s.railTabLight;
      case StudioRailTab.tassel:
        return s.railTabTassel;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final lang = s.lang;
    final accent =
        Color.lerp(_theme.inkAccent, const Color(0xFFE4D3B3), 0.45)!;

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) > 240) {
          widget.onClose();
        }
      },
      child: SizedBox(
        width: widget.width,
        child: ClipRRect(
          borderRadius: const BorderRadius.horizontal(left: Radius.circular(24)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xAD0A0C10),
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(24)),
                border: Border(
                  left: BorderSide(
                    color: accent.withValues(alpha: 0.22),
                    width: 0.8,
                  ),
                  top: BorderSide(
                    color: accent.withValues(alpha: 0.22),
                    width: 0.8,
                  ),
                  bottom: BorderSide(
                    color: accent.withValues(alpha: 0.22),
                    width: 0.8,
                  ),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x88000000),
                    blurRadius: 20,
                    offset: Offset(-6, 0),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                  SizedBox(
                    height: 38,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 4, 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _tabTitle(s, _tab).toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Marcellus',
                                fontSize: 10.5,
                                letterSpacing: 1.8,
                                color: accent,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: widget.onClose,
                            tooltip: s.railCloseTooltip,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 30,
                              height: 30,
                            ),
                            icon: Icon(
                              Icons.close,
                              size: 16,
                              color: _theme.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildCategoryStrip(s, accent),
                        Container(
                          width: 1,
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        Expanded(
                          child: _buildOptionsColumn(s, lang, accent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryStrip(AppStrings s, Color accent) {
    final items = <(StudioRailTab, IconData, String)>[
      (StudioRailTab.stone, Icons.diamond_outlined, s.railTabStone),
      (StudioRailTab.cut, Icons.hexagon_outlined, s.railTabCut),
      (StudioRailTab.cord, Icons.linear_scale, s.railTabCord),
      (StudioRailTab.backdrop, Icons.texture, s.railTabBackdrop),
      (StudioRailTab.light, Icons.wb_sunny_outlined, s.railTabLight),
      (StudioRailTab.tassel, Icons.auto_awesome_outlined, s.railTabTassel),
    ];

    Widget buildTabCell(StudioRailTab tab, IconData icon, String label) {
      final active = _tab == tab;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectTab(tab),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 48,
              padding: const EdgeInsets.symmetric(
                vertical: 9,
                horizontal: 2,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: active
                    ? accent.withValues(alpha: 0.16)
                    : Colors.transparent,
                border: Border.all(
                  color: active
                      ? accent.withValues(alpha: 0.68)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: active ? accent : _theme.inkSecondary,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 9.0,
                      letterSpacing: 0.2,
                      color: active ? _theme.inkPrimary : _theme.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: 56,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight >= 340) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (tab, icon, label) in items)
                  Expanded(child: buildTabCell(tab, icon, label)),
              ],
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (tab, icon, label) in items)
                  buildTabCell(tab, icon, label),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOptionsColumn(AppStrings s, AppLanguage lang, Color accent) {
    switch (_tab) {
      case StudioRailTab.stone:
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
          children: [
            _buildBeadCountToggle(accent),
            const SizedBox(height: 8),
            _buildAltinSaltanatCard(lang),
            const SizedBox(height: 10),
            for (final theme in TesbihTheme.all) _buildStoneItem(theme, lang),
          ],
        );
      case StudioRailTab.cut:
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
          children: [
            _buildBeadSizeToggle(lang, accent),
            const SizedBox(height: 10),
            for (final c in BeadCutStyle.values) _buildCutItem(c, lang, accent),
            const SizedBox(height: 8),
            _buildInlayToggle(s, accent),
          ],
        );
      case StudioRailTab.cord:
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
          children: [
            for (final cc in CordColorOption.values)
              _buildDiscItem(
                label: cc.label(lang),
                selected: cc == _cordColor,
                accent: accent,
                disc: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.3),
                      colors: [
                        Color.lerp(cc.swatchColor, Colors.white, 0.28)!,
                        cc.swatchColor,
                      ],
                    ),
                  ),
                ),
                onTap: () {
                  setState(() => _cordColor = cc);
                  _emitCraft();
                },
              ),
          ],
        );
      case StudioRailTab.backdrop:
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
          children: [
            for (final bg in StudioBackdrop.values)
              _buildDiscItem(
                label: bg.label(lang),
                selected: bg == _backdrop,
                accent: accent,
                disc: _buildBackdropSwatch(bg, accent),
                onTap: () {
                  setState(() => _backdrop = bg);
                  _emitCraft();
                },
              ),
          ],
        );
      case StudioRailTab.light:
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
          children: [
            for (final atm in StudioAtmosphere.values)
              _buildDiscItem(
                label: atm.label(lang),
                selected: atm == _atmosphere,
                accent: accent,
                disc: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.2, -0.25),
                      colors: [
                        Color.fromRGBO(
                          (atm.lightColor[0] * 255).round().clamp(0, 255),
                          (atm.lightColor[1] * 255).round().clamp(0, 255),
                          (atm.lightColor[2] * 255).round().clamp(0, 255),
                          1.0,
                        ),
                        const Color(0xFF15171D),
                      ],
                    ),
                  ),
                ),
                onTap: () {
                  setState(() => _atmosphere = atm);
                  _emitCraft();
                },
              ),
          ],
        );
      case StudioRailTab.tassel:
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
          children: [
            _sectionLabel(s.imameShapeLabel),
            const SizedBox(height: 6),
            for (final sh in ImameShape.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: InkWell(
                  onTap: () {
                    setState(() => _imameShape = sh);
                    widget.onSelectImameShape?.call(sh);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: sh == _imameShape
                          ? accent.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.04),
                      border: Border.all(
                        color: sh == _imameShape
                            ? accent
                            : Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Text(
                      sh.label(lang),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: sh == _imameShape
                            ? _theme.inkPrimary
                            : _theme.inkSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            _sectionLabel(s.tasselStyleLabel),
            const SizedBox(height: 6),
            for (final st in TasselStyle.values)
              _buildDiscItem(
                label: st.label(lang),
                selected: st == _style,
                accent: accent,
                disc: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.3),
                      colors: [
                        Color.lerp(st.swatchColor, Colors.white, 0.35)!,
                        st.swatchColor,
                      ],
                    ),
                  ),
                ),
                onTap: () {
                  setState(() => _style = st);
                  widget.onSelectTassel(_style, _tip);
                },
              ),
            const SizedBox(height: 10),
            _sectionLabel(s.tasselTipLabel),
            const SizedBox(height: 6),
            for (final tp in TasselTip.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: InkWell(
                  onTap: () {
                    setState(() => _tip = tp);
                    widget.onSelectTassel(_style, _tip);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: tp == _tip
                          ? accent.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.04),
                      border: Border.all(
                        color: tp == _tip
                            ? accent
                            : Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Text(
                      tp.label(lang),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tp == _tip
                            ? _theme.inkPrimary
                            : _theme.inkSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
    }
  }

  Widget _buildBackdropSwatch(StudioBackdrop bg, Color accent) {
    final fallback = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.25, -0.25),
          colors: [
            Color.lerp(bg.swatchColor, accent, 0.22)!,
            bg.swatchColor,
          ],
        ),
      ),
    );
    final texPath = ImameEngraver.backdropAssetPath(bg);
    if (texPath == null) return fallback;
    return ClipOval(
      child: Image.asset(
        texPath,
        width: 42,
        height: 42,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Marcellus',
        fontSize: 9.0,
        letterSpacing: 1.2,
        color: _theme.inkSecondary,
      ),
    );
  }

  Widget _buildBeadSizeToggle(AppLanguage lang, Color accent) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          for (final sz in BeadSizeOption.values)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() => _beadSize = sz);
                  widget.onSelectBeadSize?.call(sz);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: _beadSize == sz
                        ? accent.withValues(alpha: 0.18)
                        : Colors.transparent,
                    border: Border.all(
                      color: _beadSize == sz
                          ? accent.withValues(alpha: 0.72)
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    sz.label(lang),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 10.5,
                      color: _beadSize == sz
                          ? _theme.inkPrimary
                          : _theme.inkSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBeadCountToggle(Color accent) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          for (final mode in const [33, 99])
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() => _beadMode = mode);
                  widget.onSelectBeadMode(mode);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: _beadMode == mode
                        ? accent.withValues(alpha: 0.18)
                        : Colors.transparent,
                    border: Border.all(
                      color: _beadMode == mode
                          ? accent.withValues(alpha: 0.72)
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    '$mode',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 11.5,
                      color: _beadMode == mode
                          ? _theme.inkPrimary
                          : _theme.inkSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStoneItem(TesbihTheme theme, AppLanguage lang) {
    final selected = theme.id == _theme.id;
    return _buildDiscItem(
      label: theme.name(lang),
      selected: selected,
      accent: theme.inkAccent,
      disc: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: theme.swatchGradient,
          ),
        ),
      ),
      onTap: () {
        setState(() {
          _theme = theme;
          _style = theme.defaultTasselStyle;
        });
        widget.onSelectTheme(theme);
      },
    );
  }

  Widget _buildDiscItem({
    required String label,
    required bool selected,
    required Color accent,
    required Widget disc,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? accent
                        : Colors.white.withValues(alpha: 0.16),
                    width: selected ? 1.8 : 1.0,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.34),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
                child: disc,
              ),
              const SizedBox(height: 5),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'CormorantGaramond',
                  fontSize: 12.0,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  height: 1.08,
                  color: selected ? _theme.inkPrimary : _theme.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAltinSaltanatCard(AppLanguage lang) {
    final active = _theme.id == 'saf_altin' &&
        _cut == BeadCutStyle.uzunKesim &&
        _beadMode == 33;
    const gold = Color(0xFFD4AF37);
    const goldSoft = Color(0xFFF6DF85);
    return InkWell(
      onTap: () {
        final goldTheme = TesbihTheme.byId('saf_altin');
        setState(() {
          _theme = goldTheme;
          _cut = BeadCutStyle.uzunKesim;
          _beadMode = 33;
          _style = TasselStyle.goldSystem;
          _backdrop = StudioBackdrop.emerald;
        });
        widget.onSelectAltinSaltanat?.call();
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: active
                ? [
                    gold.withValues(alpha: 0.24),
                    const Color(0xFF0E3826).withValues(alpha: 0.36),
                  ]
                : [
                    gold.withValues(alpha: 0.12),
                    const Color(0xFF0E3826).withValues(alpha: 0.18),
                  ],
          ),
          border: Border.all(
            color: active ? goldSoft : gold.withValues(alpha: 0.45),
            width: active ? 1.4 : 0.9,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.workspace_premium, size: 14, color: goldSoft),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    lang == AppLanguage.tr ? 'Altın Saltanat' : 'Golden Reign',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 11.0,
                      letterSpacing: 0.4,
                      color: Color(0xFFFFF4D2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              lang == AppLanguage.tr
                  ? 'Saf Altın · Uzun 2.5:1 · 33'
                  : '24K Gold · Long 2.5:1 · 33',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'CormorantGaramond',
                fontSize: 11.5,
                color: goldSoft.withValues(alpha: 0.88),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCutItem(BeadCutStyle cut, AppLanguage lang, Color accent) {
    final active = cut == _cut;
    final (double w, double h, double radius) = switch (cut) {
      BeadCutStyle.auto => (22.0, 22.0, 7.0),
      BeadCutStyle.arpa => (18.0, 26.0, 9.0),
      BeadCutStyle.sphere => (22.0, 22.0, 11.0),
      BeadCutStyle.fici => (24.0, 20.0, 6.0),
      BeadCutStyle.capsule => (16.0, 28.0, 8.0),
      BeadCutStyle.badem => (14.0, 30.0, 10.0),
      BeadCutStyle.beyzi => (20.0, 24.0, 10.0),
      BeadCutStyle.silindir => (18.0, 26.0, 4.0),
      BeadCutStyle.kesme => (22.0, 22.0, 3.0),
      BeadCutStyle.uzunKesim => (11.0, 27.5, 2.5),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          setState(() => _cut = cut);
          _emitCraft();
        },
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: active
                ? accent.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.03),
            border: Border.all(
              color: active ? accent : Colors.white.withValues(alpha: 0.10),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 30,
                child: Center(
                  child: Container(
                    width: w,
                    height: h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.3),
                        colors: _theme.swatchGradient,
                      ),
                      border: Border.all(
                        color: active
                            ? accent
                            : Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                cut.label(lang),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: active ? _theme.inkPrimary : _theme.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInlayToggle(AppStrings s, Color accent) {
    return InkWell(
      onTap: () {
        setState(() => _inlay = !_inlay);
        _emitCraft();
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: _inlay
              ? accent.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.03),
          border: Border.all(
            color: _inlay ? accent : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome,
              size: 16,
              color: _inlay ? accent : _theme.inkSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              s.inlayChip,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.15,
                color: _inlay ? _theme.inkPrimary : _theme.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
