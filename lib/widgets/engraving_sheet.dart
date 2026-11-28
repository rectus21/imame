import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/engraving_config.dart';
import '../models/tesbih_theme.dart';
import 'sheet_theme.dart';

class EngravingSheet extends StatefulWidget {
  const EngravingSheet({
    super.key,
    required this.strings,
    required this.theme,
    required this.initialConfig,
    required this.onChanged,
  });

  final AppStrings strings;
  final TesbihTheme theme;
  final EngravingConfig initialConfig;
  final ValueChanged<EngravingConfig> onChanged;

  @override
  State<EngravingSheet> createState() => _EngravingSheetState();
}

class _EngravingSheetState extends State<EngravingSheet> {
  late EngravingConfig _cfg;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _cfg = widget.initialConfig;
    _controller = TextEditingController(text: _cfg.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update(EngravingConfig next) {
    setState(() => _cfg = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final accent = ImameSheetTheme.softAccent(t);
    final s = widget.strings;
    final lang = s.lang;

    return ImameSheetTheme.wrapFrostedSheet(
      accent: accent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.84,
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        10,
        18,
        18 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ImameSheetTheme.grabHandle(),
              Row(
                children: [
                  Text(
                    s.imameSheetTitle,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 12,
                      letterSpacing: 2.1,
                      color: accent,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      s.done,
                      style: const TextStyle(
                        fontFamily: 'Marcellus',
                        fontSize: 12,
                        letterSpacing: 1.5,
                        color: ImameSheetTheme.ivoryInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                maxLength: 18,
                style: TextStyle(
                  color: ImameSheetTheme.ivoryInk,
                  fontFamily: _cfg.scriptStyle.fontFamily,
                  fontSize: 18,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: s.nameHint,
                  hintStyle: TextStyle(
                    color: ImameSheetTheme.mutedInk.withValues(alpha: 0.65),
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.04),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                      width: 0.8,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: accent),
                  ),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: ImameSheetTheme.mutedInk,
                            size: 18,
                          ),
                          onPressed: () {
                            _controller.clear();
                            _update(_cfg.copyWith(text: ''));
                          },
                        )
                      : null,
                ),
                onChanged: (val) => _update(_cfg.copyWith(text: val)),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final preset in EngravingConfig.hatPresets)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(
                            preset,
                            style: const TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 15,
                              color: ImameSheetTheme.ivoryInk,
                            ),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.05),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.12),
                            width: 0.8,
                          ),
                          onPressed: () {
                            _controller.text = preset;
                            _update(
                              _cfg.copyWith(
                                text: preset,
                                scriptStyle: ScriptStyle.hat,
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.imameShapeLabel,
                style: const TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: ImameSheetTheme.mutedInk,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ImameShape.values.map((sh) {
                  final active = sh == _cfg.shape;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    label: Text(
                      sh.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active
                            ? ImameSheetTheme.ivoryInk
                            : ImameSheetTheme.mutedInk,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: accent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? accent.withValues(alpha: 0.72)
                          : Colors.white.withValues(alpha: 0.10),
                      width: 0.8,
                    ),
                    onSelected: (_) => _update(_cfg.copyWith(shape: sh)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                s.metalLabel,
                style: const TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: ImameSheetTheme.mutedInk,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: EngravingMetal.values.map((m) {
                  final active = m == _cfg.metal;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    avatar: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: m.swatchColor,
                      ),
                    ),
                    label: Text(
                      m.label(lang),
                      style: TextStyle(
                        fontSize: 12,
                        color: active
                            ? ImameSheetTheme.ivoryInk
                            : ImameSheetTheme.mutedInk,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: accent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? accent.withValues(alpha: 0.72)
                          : Colors.white.withValues(alpha: 0.10),
                      width: 0.8,
                    ),
                    onSelected: (_) => _update(_cfg.copyWith(metal: m)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.craftLabel,
                          style: const TextStyle(
                            fontFamily: 'Marcellus',
                            fontSize: 10,
                            letterSpacing: 1.8,
                            color: ImameSheetTheme.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: CraftMode.values.map((c) {
                            final active = c == _cfg.craftMode;
                            return ChoiceChip(
                              selected: active,
                              showCheckmark: false,
                              label: Text(
                                c.label(lang),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: active
                                      ? ImameSheetTheme.ivoryInk
                                      : ImameSheetTheme.mutedInk,
                                ),
                              ),
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.04),
                              selectedColor: accent.withValues(alpha: 0.16),
                              side: BorderSide(
                                color: active
                                    ? accent.withValues(alpha: 0.72)
                                    : Colors.white.withValues(alpha: 0.10),
                                width: 0.8,
                              ),
                              onSelected: (_) =>
                                  _update(_cfg.copyWith(craftMode: c)),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.layoutLabel,
                          style: const TextStyle(
                            fontFamily: 'Marcellus',
                            fontSize: 10,
                            letterSpacing: 1.8,
                            color: ImameSheetTheme.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: EngravingLayout.values.map((l) {
                            final active = l == _cfg.layout;
                            return ChoiceChip(
                              selected: active,
                              showCheckmark: false,
                              label: Text(
                                l.label(lang),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: active
                                      ? ImameSheetTheme.ivoryInk
                                      : ImameSheetTheme.mutedInk,
                                ),
                              ),
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.04),
                              selectedColor: accent.withValues(alpha: 0.16),
                              side: BorderSide(
                                color: active
                                    ? accent.withValues(alpha: 0.72)
                                    : Colors.white.withValues(alpha: 0.10),
                                width: 0.8,
                              ),
                              onSelected: (_) =>
                                  _update(_cfg.copyWith(layout: l)),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.scriptLabel,
                style: const TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: ImameSheetTheme.mutedInk,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: ScriptStyle.values.map((st) {
                  final active = st == _cfg.scriptStyle;
                  return ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    label: Text(
                      st.label(lang),
                      style: TextStyle(
                        fontFamily: st.fontFamily,
                        fontStyle: st.isItalic ? FontStyle.italic : FontStyle.normal,
                        fontSize: 14,
                        color: active
                            ? ImameSheetTheme.ivoryInk
                            : ImameSheetTheme.mutedInk,
                      ),
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: accent.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: active
                          ? accent.withValues(alpha: 0.72)
                          : Colors.white.withValues(alpha: 0.10),
                      width: 0.8,
                    ),
                    onSelected: (_) => _update(_cfg.copyWith(scriptStyle: st)),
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
