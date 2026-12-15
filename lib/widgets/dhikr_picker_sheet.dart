import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/tesbih_theme.dart';
import 'sheet_theme.dart';

class DhikrPickerSheet extends StatefulWidget {
  const DhikrPickerSheet({
    super.key,
    required this.strings,
    required this.theme,
    required this.currentDhikr,
    required this.customDhikrs,
    required this.onSelect,
    required this.onAddCustom,
    required this.onDeleteCustom,
    this.onOpenTesbihatGuide,
  });

  final AppStrings strings;
  final TesbihTheme theme;
  final DhikrItem currentDhikr;
  final List<DhikrItem> customDhikrs;
  final ValueChanged<DhikrItem> onSelect;
  final ValueChanged<DhikrItem> onAddCustom;
  final ValueChanged<DhikrItem> onDeleteCustom;
  final VoidCallback? onOpenTesbihatGuide;

  @override
  State<DhikrPickerSheet> createState() => _DhikrPickerSheetState();
}

class _DhikrPickerSheetState extends State<DhikrPickerSheet> {
  bool _showAddForm = false;
  final _titleCtrl = TextEditingController();
  final _arabicCtrl = TextEditingController();
  final _targetCtrl = TextEditingController(text: '33');

  @override
  void dispose() {
    _titleCtrl.dispose();
    _arabicCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  bool get _titleValid => _titleCtrl.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Re-evaluate the save button / warning as the title is typed.
    _titleCtrl.addListener(() => setState(() {}));
  }

  void _saveCustom() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    final target = int.tryParse(_targetCtrl.text.trim()) ?? 33;
    final clamped = target.clamp(1, 9999);
    final item = DhikrItem(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      arabic: _arabicCtrl.text.trim(),
      titleTr: title,
      titleEn: title,
      meaningTr: '${widget.strings.isTr ? "Hedef" : "Target"}: $clamped',
      meaningEn: 'Target: $clamped',
      targetPerRound: clamped,
      isCustom: true,
    );
    widget.onAddCustom(item);
    widget.onSelect(item);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final accent = ImameSheetTheme.softAccent(t);
    final s = widget.strings;
    final lang = s.lang;
    final all = [...DhikrItem.defaults, ...widget.customDhikrs];

    return ImameSheetTheme.wrapFrostedSheet(
      accent: accent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.84,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ImameSheetTheme.grabHandle(),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    s.dhikrTitle,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 12,
                      letterSpacing: 2.2,
                      color: accent,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _showAddForm = !_showAddForm),
                    icon: Icon(
                      _showAddForm ? Icons.close : Icons.add,
                      size: 16,
                      color: accent,
                    ),
                    label: Text(
                      _showAddForm ? s.cancel : s.addCustomDhikr,
                      style: TextStyle(fontSize: 12, color: accent),
                    ),
                  ),
                ],
              ),
              if (_showAddForm) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.white.withValues(alpha: 0.04),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.30),
                      width: 0.8,
                    ),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _titleCtrl,
                        style: const TextStyle(
                          color: ImameSheetTheme.ivoryInk,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: s.customTitleHint,
                          hintStyle: const TextStyle(
                            color: ImameSheetTheme.mutedInk,
                          ),
                          errorText:
                              _titleValid ? null : s.customTitleRequired,
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _arabicCtrl,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                color: ImameSheetTheme.ivoryInk,
                                fontFamily: 'Amiri',
                                fontSize: 16,
                              ),
                              decoration: InputDecoration(
                                hintText: s.customArabicHint,
                                hintStyle: const TextStyle(
                                  color: ImameSheetTheme.mutedInk,
                                  fontSize: 12,
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _targetCtrl,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(
                                color: ImameSheetTheme.ivoryInk,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText: s.customTargetHint,
                                hintStyle: const TextStyle(
                                  color: ImameSheetTheme.mutedInk,
                                  fontSize: 12,
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: const Color(0xFF0A0C10),
                          ),
                          onPressed: _titleValid ? _saveCustom : null,
                          child: Text(s.save),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 6),
              if (widget.onOpenTesbihatGuide != null) ...[
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onOpenTesbihatGuide!();
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: accent.withValues(alpha: 0.08),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.36),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          size: 20,
                          color: accent,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.tesbihatGuideCardTitle,
                                style: const TextStyle(
                                  fontFamily: 'CormorantGaramond',
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w600,
                                  color: ImameSheetTheme.ivoryInk,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.tesbihatGuideCardDesc,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: ImameSheetTheme.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              ...all.map((item) {
                final active = item.id == widget.currentDhikr.id;
                return InkWell(
                  onTap: () {
                    widget.onSelect(item);
                    Navigator.of(context).pop();
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: active
                          ? accent.withValues(alpha: 0.11)
                          : Colors.white.withValues(alpha: 0.025),
                      border: Border.all(
                        color: active
                            ? accent.withValues(alpha: 0.58)
                            : Colors.white.withValues(alpha: 0.08),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title(lang),
                                style: const TextStyle(
                                  fontFamily: 'CormorantGaramond',
                                  fontSize: 19,
                                  fontWeight: FontWeight.w600,
                                  color: ImameSheetTheme.ivoryInk,
                                ),
                              ),
                              if (item.meaning(lang).isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  item.meaning(lang),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: ImameSheetTheme.mutedInk,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (item.arabic.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              item.arabic,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 17,
                                color: active ? accent : ImameSheetTheme.ivoryInk,
                              ),
                            ),
                          ),
                        ],
                        if (item.isCustom) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: ImameSheetTheme.mutedInk,
                            ),
                            onPressed: () {
                              widget.onDeleteCustom(item);
                              setState(() {});
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
