import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/engraving_config.dart';
import '../models/favorite_design.dart';
import '../models/tesbih_theme.dart';
import '../services/imame_engraver.dart';
import 'bead_preview.dart';
import 'imame_toast.dart';
import 'sheet_theme.dart';
import 'tasbeeh_canvas.dart' show cordRgbFor;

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
    this.previews,
    this.favorites = const [],
    this.engravingMetal = EngravingMetal.gold24k,
    this.onFavoritesChanged,
    this.onApplyFavorite,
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

  /// Real-shader preview renderer (null in tests: placeholders are shown).
  final BeadPreviewCache? previews;
  final List<FavoriteDesign> favorites;
  final EngravingMetal engravingMetal;
  final ValueChanged<List<FavoriteDesign>>? onFavoritesChanged;
  final ValueChanged<FavoriteDesign>? onApplyFavorite;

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
  late EngravingMetal _metal;
  late List<FavoriteDesign> _favorites;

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
        oldWidget.imameShape != widget.imameShape ||
        oldWidget.engravingMetal != widget.engravingMetal ||
        oldWidget.favorites != widget.favorites) {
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
    _metal = widget.engravingMetal;
    _favorites = widget.favorites;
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

  // ---------------------------------------------------------------------------
  // Favorites ("Favorilerim")
  // ---------------------------------------------------------------------------

  static const double _favCardW = 148.0;
  static const double _favCardH = 194.0;

  FavoriteDesign _currentDesign(AppLanguage lang) => FavoriteDesign(
        id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
        name: FavoriteDesign.defaultName(_theme.id, _cut, lang),
        themeId: _theme.id,
        beadMode: _beadMode,
        cut: _cut,
        beadSize: _beadSize,
        cordColor: _cordColor,
        inlay: _inlay,
        imameShape: _imameShape,
        metal: _metal,
        tasselStyle: _style,
        tasselTip: _tip,
        backdrop: _backdrop,
        atmosphere: _atmosphere,
      );

  bool _favoriteActive(FavoriteDesign f) => f.sameLook(_currentDesign(AppLanguage.tr));

  Future<String?> _askName(AppStrings s, String title, String initial) {
    final controller = TextEditingController(text: initial);
    controller.selection =
        TextSelection(baseOffset: 0, extentOffset: initial.length);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14171C),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Marcellus',
            fontSize: 17,
            color: ImameSheetTheme.ivoryInk,
          ),
        ),
        content: TextField(
          key: const ValueKey('favorite-name-field'),
          controller: controller,
          autofocus: true,
          maxLength: FavoriteDesigns.maxNameLength,
          style: const TextStyle(
            fontFamily: 'CormorantGaramond',
            fontSize: 18,
            color: ImameSheetTheme.ivoryInk,
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.favoritesCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text(s.favoritesSave),
          ),
        ],
      ),
    );
  }

  Future<void> _addFavorite(AppStrings s, Color accent) async {
    var fav = _currentDesign(s.lang);
    if (_favorites.any((e) => e.sameLook(fav))) {
      _favToast(s.favoritesDuplicate, accent, Icons.info_outline_rounded);
      return;
    }
    if (_favorites.length >= FavoriteDesigns.maxCount) {
      _favToast(s.favoritesFull(FavoriteDesigns.maxCount), accent,
          Icons.info_outline_rounded);
      return;
    }
    final typed = await _askName(s, s.favoritesNameTitle, fav.name);
    if (typed == null || !mounted) return;
    fav = fav.copyWith(name: FavoriteDesigns.cleanName(typed, fav.name));
    final (next, result) = FavoriteDesigns.add(_favorites, fav);
    switch (result) {
      case FavoriteAddResult.added:
        setState(() => _favorites = next);
        widget.onFavoritesChanged?.call(next);
        _favToast(s.favoritesAdded, accent, Icons.favorite_rounded);
      case FavoriteAddResult.duplicate:
        _favToast(s.favoritesDuplicate, accent, Icons.info_outline_rounded);
      case FavoriteAddResult.full:
        _favToast(s.favoritesFull(FavoriteDesigns.maxCount), accent,
            Icons.info_outline_rounded);
    }
  }

  void _favToast(String msg, Color accent, IconData icon) {
    if (!mounted) return;
    ImameToast.show(context, message: msg, accentColor: accent, icon: icon);
  }

  void _applyFavorite(FavoriteDesign f) {
    setState(() {
      _theme = TesbihTheme.byId(f.themeId);
      _beadMode = f.beadMode;
      _cut = f.cut;
      _beadSize = f.beadSize;
      _cordColor = f.cordColor;
      _inlay = f.inlay;
      _imameShape = f.imameShape;
      _metal = f.metal;
      _style = f.tasselStyle;
      _tip = f.tasselTip;
      _backdrop = f.backdrop;
      _atmosphere = f.atmosphere;
    });
    widget.onApplyFavorite?.call(f);
  }

  Future<void> _openFavoriteMenu(
      FavoriteDesign f, AppStrings s, Color accent) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF14171C),
        title: Text(
          f.name,
          style: const TextStyle(
            fontFamily: 'Marcellus',
            fontSize: 16,
            color: ImameSheetTheme.ivoryInk,
          ),
        ),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('rename'),
            child: Row(children: [
              Icon(Icons.edit_outlined, size: 18, color: accent),
              const SizedBox(width: 12),
              Expanded(child: Text(s.favoritesRename)),
            ]),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('remove'),
            child: Row(children: [
              const Icon(Icons.favorite_border_rounded,
                  size: 18, color: Color(0xFFE5877A)),
              const SizedBox(width: 12),
              Expanded(child: Text(s.favoritesRemove)),
            ]),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'remove') {
      await _confirmDeleteFavorite(f, s, accent);
    } else {
      final typed = await _askName(s, s.favoritesRename, f.name);
      if (typed == null || !mounted) return;
      final next = FavoriteDesigns.rename(_favorites, f.id, typed);
      setState(() => _favorites = next);
      widget.onFavoritesChanged?.call(next);
    }
  }

  Future<void> _confirmDeleteFavorite(
      FavoriteDesign f, AppStrings s, Color accent) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14171C),
        title: Text(
          s.favoritesDeleteTitle,
          style: const TextStyle(
            fontFamily: 'Marcellus',
            fontSize: 17,
            color: ImameSheetTheme.ivoryInk,
          ),
        ),
        content: Text(
          f.name,
          style: const TextStyle(
            fontFamily: 'CormorantGaramond',
            fontSize: 16,
            color: ImameSheetTheme.mutedInk,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.favoritesCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              s.favoritesDelete,
              style: const TextStyle(color: Color(0xFFE5877A)),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final next = FavoriteDesigns.remove(_favorites, f.id);
    setState(() => _favorites = next);
    widget.onFavoritesChanged?.call(next);
  }

  BoxDecoration _favCardDecoration({
    required bool active,
    required Color accent,
    Color tint = const Color(0xFF1A1E26),
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(tint, Colors.black, 0.45)!,
          const Color(0xFF07090C),
        ],
      ),
      border: Border.all(
        color: active ? accent : Colors.white.withValues(alpha: 0.14),
        width: active ? 1.6 : 0.9,
      ),
      boxShadow: active
          ? [BoxShadow(color: accent.withValues(alpha: 0.28), blurRadius: 14)]
          : null,
    );
  }

  Widget _buildAddFavoriteCard(AppStrings s, Color accent) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _addFavorite(s, accent),
      child: Container(
        width: _favCardW,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: accent.withValues(alpha: 0.06),
          border: Border.all(color: accent.withValues(alpha: 0.55)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: accent.withValues(alpha: 0.7)),
              ),
              child: Icon(Icons.favorite_border_rounded,
                  size: 22, color: accent),
            ),
            const SizedBox(height: 10),
            Text(
              s.favoritesAdd,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(
                fontFamily: 'Marcellus',
                fontSize: 13,
                color: ImameSheetTheme.ivoryInk,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.favoritesHint,
              textAlign: TextAlign.center,
              maxLines: 3,
              style: const TextStyle(
                fontFamily: 'CormorantGaramond',
                fontSize: 12,
                height: 1.1,
                color: ImameSheetTheme.mutedInk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoriteCard(
      FavoriteDesign f, AppStrings s, Color accent, double width) {
    final active = _favoriteActive(f);
    final theme = TesbihTheme.byId(f.themeId);
    final lang = s.lang;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _applyFavorite(f),
      onLongPress: () => _openFavoriteMenu(f, s, accent),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: width,
        decoration: _favCardDecoration(
          active: active,
          accent: accent,
          tint: theme.swatchGradient.first,
        ),
        child: Stack(
          children: [
            Positioned.fill(child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(17)),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final previews = widget.previews;
                    if (previews == null) return const SizedBox.expand();
                    return BeadPreview(
                      cache: previews,
                      spec: BeadPreviewSpec.strand(
                        themeId: f.themeId,
                        cut: f.cut,
                        cordRgb: cordRgbFor(f.cordColor, f.tasselStyle),
                        metal: f.metal,
                        inlay: f.inlay,
                        size: Size(
                          c.maxWidth.floorToDouble(),
                          c.maxHeight.floorToDouble(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    f.name,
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
                    '${f.beadMode} · ${f.cordColor.label(lang)}',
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
        )),
            Positioned(
              top: 4,
              right: 4,
              child: Tooltip(
                message: s.favoritesMenuTooltip,
                child: InkResponse(
                  key: ValueKey('favorite-menu-${f.id}'),
                  onTap: () => _openFavoriteMenu(f, s, accent),
                  radius: 20,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.45),
                    ),
                    child: const Icon(Icons.more_horiz_rounded,
                        size: 18, color: ImameSheetTheme.ivoryInk),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesStrip(AppStrings s, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Icon(Icons.favorite_rounded, size: 16, color: accent),
              const SizedBox(width: 8),
              Text(
                s.favoritesTitle,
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
          height: _favCardH,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _favorites.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => i == 0
                ? _buildAddFavoriteCard(s, accent)
                : _buildFavoriteCard(_favorites[i - 1], s, accent, _favCardW),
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
                    _buildFavoritesStrip(s, accent),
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
      disc: _buildStoneSwatch(theme),
      onTap: () {
        setState(() {
          _theme = theme;
          _style = theme.defaultTasselStyle;
        });
        widget.onSelectTheme(theme);
      },
    );
  }

  Widget _buildStoneSwatch(TesbihTheme theme) {
    final flat = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: theme.swatchGradient,
        ),
      ),
    );
    final previews = widget.previews;
    if (previews == null) return flat;
    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [Color(0xFF1B1E24), Color(0xFF090A0D)],
        ),
      ),
      child: BeadPreview(
        cache: previews,
        spec: BeadPreviewSpec.swatch(
          themeId: theme.id,
          size: const Size(44, 44),
        ),
      ),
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
