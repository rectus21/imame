import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/engraving_config.dart';
import '../models/tesbih_theme.dart';
import '../services/imame_engraver.dart';
import 'sheet_theme.dart';

enum StudioRailTab { stone, cut, cord, backdrop, light, tassel }

/// [rail] is the legacy right-edge rail; [sheet] is the half-height bottom
/// sheet used by the quick bar's "Atölye" button.
enum StudioRailLayout { rail, sheet }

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
    this.layout = StudioRailLayout.rail,
    this.onOpenImame,
    this.onInspectClosely,
    this.sheetHeight,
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
  final StudioRailLayout layout;
  final VoidCallback? onOpenImame;

  /// Sheet layout only: closes the sheet and opens the showcase (vitrin) view.
  final VoidCallback? onInspectClosely;

  /// Sheet layout only; defaults to 54% of the screen height.
  final double? sheetHeight;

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

    if (widget.layout == StudioRailLayout.sheet) {
      return _buildSheet(context, s, lang, accent);
    }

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
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
                            children: _optionChildren(s, lang, accent),
                          ),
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

  // ---------------------------------------------------------------------------
  // Half-height sheet layout (quick bar "Atölye")
  // ---------------------------------------------------------------------------

  static const List<_CollectionSpec> _collections = <_CollectionSpec>[
    _CollectionSpec(
      id: 'altin_saltanat',
      nameTr: 'Altın Saltanat',
      nameEn: 'Golden Reign',
      subTr: 'Saf Altın · 33',
      subEn: '24K Gold · 33',
      colors: [Color(0xFFFBE8A0), Color(0xFFB98414), Color(0xFF5E3C04)],
      ring: Color(0xFFF3D77A),
      long: true,
    ),
    _CollectionSpec(
      id: 'oltu',
      nameTr: 'Erzurum Oniks',
      nameEn: 'Erzurum Onyx',
      subTr: 'Oltu · 925 gümüş',
      subEn: 'Jet · 925 silver',
      colors: [Color(0xFF4A505C), Color(0xFF14161B), Color(0xFF050506)],
    ),
    _CollectionSpec(
      id: 'bal_kehribar',
      nameTr: 'Bal Kehribar',
      nameEn: 'Honey Amber',
      subTr: 'Şeffaf kehribar',
      subEn: 'Clear amber',
      colors: [Color(0xFFFFE27A), Color(0xFFD9820A), Color(0xFF7A3A02)],
      ring: Color(0xFFE2B24A),
    ),
    _CollectionSpec(
      id: 'yesim',
      nameTr: 'Zümrüt Yeşim',
      nameEn: 'Emerald Jade',
      subTr: 'Yeşim taşı',
      subEn: 'Jade stone',
      colors: [Color(0xFF59C58C), Color(0xFF1F7048), Color(0xFF0A2E1D)],
      ring: Color(0xFFD6C27A),
    ),
    _CollectionSpec(
      id: 'lapis',
      nameTr: 'Lapis Lazuli',
      nameEn: 'Lapis Lazuli',
      subTr: 'Derin mavi',
      subEn: 'Deep blue',
      colors: [Color(0xFF4F7BE0), Color(0xFF173F9A), Color(0xFF081644)],
      ring: Color(0xFFE0C877),
    ),
  ];

  bool _collectionActive(_CollectionSpec c) {
    if (c.id == 'altin_saltanat') {
      return _theme.id == 'saf_altin' &&
          _cut == BeadCutStyle.uzunKesim &&
          _beadMode == 33;
    }
    return _theme.id == c.id;
  }

  void _selectCollection(_CollectionSpec c) {
    if (c.id == 'altin_saltanat') {
      final goldTheme = TesbihTheme.byId('saf_altin');
      setState(() {
        _theme = goldTheme;
        _cut = BeadCutStyle.uzunKesim;
        _beadMode = 33;
        _style = TasselStyle.goldSystem;
        _backdrop = StudioBackdrop.emerald;
      });
      widget.onSelectAltinSaltanat?.call();
      return;
    }
    final theme = TesbihTheme.byId(c.id);
    setState(() {
      _theme = theme;
      _style = theme.defaultTasselStyle;
    });
    widget.onSelectTheme(theme);
  }

  Widget _buildCollectionCard(_CollectionSpec c, AppLanguage lang, Color accent,
      double width) {
    final active = _collectionActive(c);
    final gold = c.ring;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectCollection(c),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(c.colors[1], Colors.black, 0.55)!,
              const Color(0xFF07090C),
            ],
          ),
          border: Border.all(
            color: active ? gold : Colors.white.withValues(alpha: 0.14),
            width: active ? 1.6 : 0.9,
          ),
          boxShadow: active
              ? [BoxShadow(color: gold.withValues(alpha: 0.28), blurRadius: 14)]
              : null,
        ),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 2),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _StrandPreviewPainter(
                    colors: c.colors,
                    ring: c.ring,
                    long: c.long,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    lang == AppLanguage.tr ? c.nameTr : c.nameEn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 13,
                      color: active
                          ? const Color(0xFFFFF4D2)
                          : ImameSheetTheme.ivoryInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lang == AppLanguage.tr ? c.subTr : c.subEn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'CormorantGaramond',
                      fontSize: 12,
                      color: ImameSheetTheme.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollectionStrip(AppStrings s, AppLanguage lang, Color accent) {
    const cardW = 148.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Icon(Icons.diamond_outlined, size: 16, color: accent),
              const SizedBox(width: 8),
              Text(
                s.collectionsTitle,
                style: const TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 13,
                  letterSpacing: 0.6,
                  color: ImameSheetTheme.ivoryInk,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _collections.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) =>
                _buildCollectionCard(_collections[i], lang, accent, cardW),
          ),
        ),
      ],
    );
  }

  Widget _buildSheetTabs(AppStrings s, Color accent) {
    final items = <(StudioRailTab, IconData, String)>[
      (StudioRailTab.stone, Icons.diamond_outlined, s.railTabStone),
      (StudioRailTab.cut, Icons.hexagon_outlined, s.railTabCut),
      (StudioRailTab.cord, Icons.linear_scale, s.railTabCord),
      (StudioRailTab.backdrop, Icons.texture, s.railTabBackdrop),
      (StudioRailTab.light, Icons.wb_sunny_outlined, s.railTabLight),
      (StudioRailTab.tassel, Icons.auto_awesome_outlined, s.railTabTassel),
    ];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          for (final (tab, icon, label) in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _selectTab(tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    color: _tab == tab
                        ? accent.withValues(alpha: 0.16)
                        : Colors.transparent,
                    border: Border.all(
                      color: _tab == tab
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
                        color: _tab == tab ? accent : _theme.inkSecondary,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontFamily: 'Marcellus',
                          fontSize: 9.5,
                          color: _tab == tab
                              ? _theme.inkPrimary
                              : _theme.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _headerPill(
      IconData icon, String label, Color accent, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: accent.withValues(alpha: 0.13),
          border: Border.all(color: accent.withValues(alpha: 0.34), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Marcellus',
                fontSize: 11.5,
                color: ImameSheetTheme.ivoryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSheet(
    BuildContext context,
    AppStrings s,
    AppLanguage lang,
    Color accent,
  ) {
    final height = widget.sheetHeight ??
        MediaQuery.sizeOf(context).height * 0.54;
    return ImameSheetTheme.wrapFrostedSheet(
      accent: accent,
      constraints: BoxConstraints.tightFor(height: height),
      child: Column(
        children: [
          const SizedBox(height: 10),
          ImameSheetTheme.grabHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 10, 8),
            child: Row(
              children: [
                Icon(Icons.handyman_outlined, size: 24, color: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.studioSheetTitle,
                        style: const TextStyle(
                          fontFamily: 'Marcellus',
                          fontSize: 20,
                          color: ImameSheetTheme.ivoryInk,
                        ),
                      ),
                      Text(
                        s.studioSheetSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.2,
                          color: ImameSheetTheme.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onOpenImame != null ||
                    widget.onInspectClosely != null) ...[
                  IntrinsicWidth(
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.onOpenImame != null)
                        _headerPill(
                            Icons.auto_fix_high_rounded,
                            s.imameButton,
                            accent,
                            widget.onOpenImame!),
                      if (widget.onOpenImame != null &&
                          widget.onInspectClosely != null)
                        const SizedBox(height: 4),
                      if (widget.onInspectClosely != null)
                        _headerPill(
                            Icons.zoom_in_rounded,
                            s.inspectClosely,
                            accent,
                            widget.onInspectClosely!),
                    ],
                  ),
                  ),
                  const SizedBox(width: 4),
                ],
                IconButton(
                  onPressed: widget.onClose,
                  tooltip: s.railCloseTooltip,
                  icon: const Icon(
                    Icons.close,
                    size: 20,
                    color: ImameSheetTheme.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          _buildSheetTabs(s, accent),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                const hPad = 16.0;
                const gap = 8.0;
                final usable = c.maxWidth - hPad * 2;
                final cols = math.max(3, (usable / 112).floor());
                final cellW = (usable - gap * (cols - 1)) / cols;
                final cells = <Widget>[];
                for (final w in _optionChildren(s, lang, accent)) {
                  if (w is _RailOnly) continue;
                  if (w is SizedBox && w.child == null) continue;
                  if (w is _Full) {
                    cells.add(SizedBox(width: usable, child: w.child));
                  } else {
                    cells.add(SizedBox(width: cellW, child: w));
                  }
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: 22),
                  children: [
                    _buildCollectionStrip(s, lang, accent),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: hPad),
                      child: Wrap(
                        spacing: gap,
                        runSpacing: 2,
                        children: cells,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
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

  List<Widget> _optionChildren(AppStrings s, AppLanguage lang, Color accent) {
    switch (_tab) {
      case StudioRailTab.stone:
        return [
            _Full(child: _buildBeadCountToggle(accent)),
            const SizedBox(height: 8),
            _RailOnly(child: _buildAltinSaltanatCard(lang)),
            const SizedBox(height: 10),
            for (final theme in TesbihTheme.all) _buildStoneItem(theme, lang),
          ];
      case StudioRailTab.cut:
        return [
            _Full(child: _buildBeadSizeToggle(lang, accent)),
            const SizedBox(height: 10),
            for (final c in BeadCutStyle.values) _buildCutItem(c, lang, accent),
            const SizedBox(height: 8),
            _Full(child: _buildInlayToggle(s, accent)),
          ];
      case StudioRailTab.cord:
        return [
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
          ];
      case StudioRailTab.backdrop:
        return [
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
          ];
      case StudioRailTab.light:
        return [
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
          ];
      case StudioRailTab.tassel:
        return [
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
          ];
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
    return _Full(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Marcellus',
          fontSize: 9.0,
          letterSpacing: 1.2,
          color: _theme.inkSecondary,
        ),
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

/// Marks an option that spans the whole row in the sheet layout.
class _Full extends StatelessWidget {
  const _Full({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Option shown only in the legacy rail layout.
class _RailOnly extends StatelessWidget {
  const _RailOnly({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _CollectionSpec {
  const _CollectionSpec({
    required this.id,
    required this.nameTr,
    required this.nameEn,
    required this.subTr,
    required this.subEn,
    required this.colors,
    this.ring = const Color(0xFFD9DEE6),
    this.long = false,
  });

  final String id;
  final String nameTr;
  final String nameEn;
  final String subTr;
  final String subEn;
  final List<Color> colors;
  final Color ring;
  final bool long;
}

/// Procedural preview of a short strand: three beads, metal rings and a cord.
class _StrandPreviewPainter extends CustomPainter {
  _StrandPreviewPainter({
    required this.colors,
    required this.ring,
    required this.long,
  });

  final List<Color> colors;
  final Color ring;
  final bool long;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final beadW = long ? size.width * 0.34 : size.width * 0.50;
    final beadH = long ? size.height * 0.29 : size.height * 0.27;
    final gap = size.height * 0.035;
    const count = 3;
    final total = count * beadH + (count - 1) * gap;
    var y = (size.height - total) / 2;

    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, size.height),
      Paint()
        ..color = ring.withValues(alpha: 0.35)
        ..strokeWidth = 1.2,
    );

    for (var i = 0; i < count; i++) {
      final rect = Rect.fromLTWH(cx - beadW / 2, y, beadW, beadH);
      final rrect = RRect.fromRectAndRadius(
        rect,
        Radius.circular(long ? beadW * 0.28 : beadW * 0.5),
      );
      canvas.drawShadow(Path()..addRRect(rrect), Colors.black, 4, true);
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.45, -0.5),
            radius: 1.0,
            colors: colors,
          ).createShader(rect),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.18),
      );
      // specular glint
      canvas.drawOval(
        Rect.fromLTWH(
          rect.left + beadW * 0.18,
          rect.top + beadH * 0.12,
          beadW * 0.22,
          beadH * 0.20,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.32),
      );
      if (i < count - 1) {
        final ringY = y + beadH + gap / 2;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, ringY),
              width: beadW * 0.78,
              height: math.max(3.0, gap * 1.3),
            ),
            const Radius.circular(2),
          ),
          Paint()..color = ring,
        );
      }
      y += beadH + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _StrandPreviewPainter old) =>
      old.colors != colors || old.ring != ring || old.long != long;
}
