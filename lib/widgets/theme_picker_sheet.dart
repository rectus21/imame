import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/tesbih_theme.dart';

class ThemePickerSheet extends StatefulWidget {
  const ThemePickerSheet({
    super.key,
    required this.strings,
    required this.currentTheme,
    required this.beadMode,
    required this.tasselStyle,
    required this.tasselTip,
    required this.atmosphere,
    required this.backdrop,
    required this.cordColor,
    required this.cutStyle,
    required this.inlayEnabled,
    required this.onSelectTheme,
    required this.onSelectBeadMode,
    required this.onSelectTassel,
    required this.onSelectCraftVisuals,
  });

  final AppStrings strings;
  final TesbihTheme currentTheme;
  final int beadMode;
  final TasselStyle tasselStyle;
  final TasselTip tasselTip;
  final StudioAtmosphere atmosphere;
  final StudioBackdrop backdrop;
  final CordColorOption cordColor;
  final BeadCutStyle cutStyle;
  final bool inlayEnabled;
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

  @override
  State<ThemePickerSheet> createState() => _ThemePickerSheetState();
}

class _ThemePickerSheetState extends State<ThemePickerSheet> {
  late TesbihTheme _theme;
  late int _beadMode;
  late TasselStyle _style;
  late TasselTip _tip;
  late StudioAtmosphere _atmosphere;
  late StudioBackdrop _backdrop;
  late CordColorOption _cordColor;
  late BeadCutStyle _cut;
  late bool _inlay;

  @override
  void initState() {
    super.initState();
    _theme = widget.currentTheme;
    _beadMode = widget.beadMode;
    _style = widget.tasselStyle;
    _tip = widget.tasselTip;
    _atmosphere = widget.atmosphere;
    _backdrop = widget.backdrop;
    _cordColor = widget.cordColor;
    _cut = widget.cutStyle;
    _inlay = widget.inlayEnabled;
  }

  void _emitCraft() {
    widget.onSelectCraftVisuals(_atmosphere, _backdrop, _cordColor, _cut, _inlay);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final lang = s.lang;

    return Container(
      clipBehavior: Clip.antiAlias,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: const Color(0xF508090C),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: _theme.inkAccent.withValues(alpha: 0.24),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Text(
                    s.themesTitle,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 12,
                      letterSpacing: 2.2,
                      color: _theme.inkAccent,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: _theme.inkSecondary, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                s.beadCountLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final mode in const [33, 99])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: _beadMode == mode,
                        showCheckmark: false,
                        label: Text(
                          mode == 33 ? s.beads33 : s.beads99,
                          style: TextStyle(
                            fontSize: 13,
                            color: _beadMode == mode
                                ? _theme.inkPrimary
                                : _theme.inkSecondary,
                          ),
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.04),
                        selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                        side: BorderSide(
                          color: _beadMode == mode
                              ? _theme.inkAccent
                              : Colors.white.withValues(alpha: 0.12),
                        ),
                        onSelected: (_) {
                          setState(() => _beadMode = mode);
                          widget.onSelectBeadMode(mode);
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  mainAxisExtent: 68,
                ),
                itemCount: TesbihTheme.all.length,
                itemBuilder: (context, index) {
                  final theme = TesbihTheme.all[index];
                  final selected = theme.id == _theme.id;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _theme = theme;
                        _style = theme.defaultTasselStyle;
                      });
                      widget.onSelectTheme(theme);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: selected
                            ? theme.inkAccent.withValues(alpha: 0.12)
                            : Colors.white.withValues(alpha: 0.02),
                        border: Border.all(
                          color: selected
                              ? theme.inkAccent.withValues(alpha: 0.72)
                              : Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: const Alignment(-0.35, -0.35),
                                colors: theme.swatchGradient,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  theme.name(lang),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'CormorantGaramond',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    height: 1.08,
                                    color: theme.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  theme.cutLabel(lang),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Marcellus',
                                    fontSize: 9.0,
                                    letterSpacing: 0.6,
                                    color: theme.inkAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (selected)
                            Icon(Icons.check_circle, color: theme.inkAccent, size: 14),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              Text(
                s.cutLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BeadCutStyle.values.map((c) {
                  final active = c == _cut;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    label: Text(
                      c.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active ? _theme.inkPrimary : _theme.inkSecondary,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? _theme.inkAccent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    onSelected: (_) {
                      setState(() => _cut = c);
                      _emitCraft();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                s.atmosphereLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: StudioAtmosphere.values.map((a) {
                  final active = a == _atmosphere;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    label: Text(
                      a.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active ? _theme.inkPrimary : _theme.inkSecondary,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? _theme.inkAccent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    onSelected: (_) {
                      setState(() => _atmosphere = a);
                      _emitCraft();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                s.backdropLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: StudioBackdrop.values.map((bg) {
                  final active = bg == _backdrop;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    avatar: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: bg.swatchColor,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                    ),
                    label: Text(
                      bg.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active ? _theme.inkPrimary : _theme.inkSecondary,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? _theme.inkAccent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    onSelected: (_) {
                      setState(() => _backdrop = bg);
                      _emitCraft();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                s.inlayLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              FilterChip(
                selected: _inlay,
                showCheckmark: false,
                avatar: Icon(
                  Icons.auto_awesome,
                  size: 14,
                  color: _inlay ? _theme.inkAccent : _theme.inkSecondary,
                ),
                label: Text(
                  s.inlayChip,
                  style: TextStyle(
                    fontSize: 12,
                    color: _inlay ? _theme.inkPrimary : _theme.inkSecondary,
                  ),
                ),
                backgroundColor: Colors.white.withValues(alpha: 0.04),
                selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                side: BorderSide(
                  color: _inlay
                      ? _theme.inkAccent
                      : Colors.white.withValues(alpha: 0.12),
                ),
                onSelected: (v) {
                  setState(() => _inlay = v);
                  _emitCraft();
                },
              ),
              const SizedBox(height: 14),
              Text(
                s.cordColorLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CordColorOption.values.map((cc) {
                  final active = cc == _cordColor;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    avatar: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cc.swatchColor,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.30),
                        ),
                      ),
                    ),
                    label: Text(
                      cc.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active ? _theme.inkPrimary : _theme.inkSecondary,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? _theme.inkAccent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    onSelected: (_) {
                      setState(() => _cordColor = cc);
                      _emitCraft();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                s.tasselStyleLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TasselStyle.values.map((st) {
                  final active = st == _style;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    avatar: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: st.swatchColor,
                      ),
                    ),
                    label: Text(
                      st.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active ? _theme.inkPrimary : _theme.inkSecondary,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? _theme.inkAccent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    onSelected: (_) {
                      setState(() => _style = st);
                      widget.onSelectTassel(_style, _tip);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                s.tasselTipLabel,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: _theme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TasselTip.values.map((tp) {
                  final active = tp == _tip;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    label: Text(
                      tp.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active ? _theme.inkPrimary : _theme.inkSecondary,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: _theme.inkAccent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? _theme.inkAccent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    onSelected: (_) {
                      setState(() => _tip = tp);
                      widget.onSelectTassel(_style, _tip);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
