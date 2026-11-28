import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/tesbihat_guide.dart';
import '../models/tesbih_theme.dart';
import 'sheet_theme.dart';

/// Soft-premium 7-step guided Namaz Tesbihatı flow synced with the
/// 33-33-33 Tesbih-i Fatıma bead counter.
class TesbihatGuideSheet extends StatefulWidget {
  const TesbihatGuideSheet({
    super.key,
    required this.strings,
    required this.theme,
    required this.initialStepIndex,
    required this.currentCount,
    required this.currentRound,
    required this.isTesbihatActive,
    required this.onStepChanged,
    required this.onStartBeadsStage,
  });

  final AppStrings strings;
  final TesbihTheme theme;
  final int initialStepIndex;
  final int currentCount;
  final int currentRound;
  final bool isTesbihatActive;
  final ValueChanged<int> onStepChanged;
  final ValueChanged<int> onStartBeadsStage;

  @override
  State<TesbihatGuideSheet> createState() => _TesbihatGuideSheetState();
}

class _TesbihatGuideSheetState extends State<TesbihatGuideSheet> {
  late int _index;
  bool _showReading = true;
  bool _showMeaning = true;

  @override
  void initState() {
    super.initState();
    _index =
        widget.initialStepIndex.clamp(0, TesbihatGuideStep.all.length - 1);
  }

  void _goTo(int next) {
    final clamped = next.clamp(0, TesbihatGuideStep.all.length - 1);
    if (clamped == _index) return;
    setState(() => _index = clamped);
    widget.onStepChanged(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final lang = s.lang;
    final accent = ImameSheetTheme.softAccent(widget.theme);
    const steps = TesbihatGuideStep.all;
    final step = steps[_index];
    final stageIdx = step.tesbihatStageIndex;
    final stageMatches = widget.isTesbihatActive &&
        stageIdx != null &&
        (widget.currentRound % 3) == stageIdx;

    return ImameSheetTheme.wrapFrostedSheet(
      accent: accent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ImameSheetTheme.grabHandle(),
            Row(
              children: [
                Text(
                  s.tesbihatGuideTitle,
                  style: TextStyle(
                    fontFamily: 'Marcellus',
                    fontSize: 11.5,
                    letterSpacing: 2.0,
                    color: accent,
                  ),
                ),
                const Spacer(),
                Text(
                  s.guideStepLabel(_index + 1, steps.length),
                  style: const TextStyle(
                    fontFamily: 'Marcellus',
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    color: ImameSheetTheme.mutedInk,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 30, height: 30),
                  icon: const Icon(
                    Icons.close,
                    color: ImameSheetTheme.mutedInk,
                    size: 19,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(steps.length, (i) {
                final active = i == _index;
                final done = i < _index;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _goTo(i),
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: i == steps.length - 1 ? 0 : 5,
                        top: 4,
                        bottom: 4,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: active ? 4.5 : 3.0,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: active
                              ? accent
                              : (done
                                  ? accent.withValues(alpha: 0.48)
                                  : Colors.white.withValues(alpha: 0.14)),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            step.title(lang),
                            style: const TextStyle(
                              fontFamily: 'CormorantGaramond',
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              color: ImameSheetTheme.ivoryInk,
                            ),
                          ),
                        ),
                        if (stageMatches)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: accent.withValues(alpha: 0.16),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.50),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              '${widget.currentCount} / 33',
                              style: const TextStyle(
                                fontFamily: 'Marcellus',
                                fontSize: 11,
                                color: ImameSheetTheme.ivoryInk,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white.withValues(alpha: 0.03),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.18),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        step.arabic,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 20,
                          height: 1.75,
                          color: ImameSheetTheme.ivoryInk,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilterChip(
                          selected: _showReading,
                          showCheckmark: false,
                          label: Text(
                            s.guideShowReading,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: _showReading
                                  ? ImameSheetTheme.ivoryInk
                                  : ImameSheetTheme.mutedInk,
                            ),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.04),
                          selectedColor: accent.withValues(alpha: 0.16),
                          side: BorderSide(
                            color: _showReading
                                ? accent.withValues(alpha: 0.65)
                                : Colors.white.withValues(alpha: 0.12),
                            width: 0.8,
                          ),
                          onSelected: (v) => setState(() => _showReading = v),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          selected: _showMeaning,
                          showCheckmark: false,
                          label: Text(
                            s.guideShowMeaning,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: _showMeaning
                                  ? ImameSheetTheme.ivoryInk
                                  : ImameSheetTheme.mutedInk,
                            ),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.04),
                          selectedColor: accent.withValues(alpha: 0.16),
                          side: BorderSide(
                            color: _showMeaning
                                ? accent.withValues(alpha: 0.65)
                                : Colors.white.withValues(alpha: 0.12),
                            width: 0.8,
                          ),
                          onSelected: (v) => setState(() => _showMeaning = v),
                        ),
                      ],
                    ),
                    if (_showReading) ...[
                      const SizedBox(height: 10),
                      Text(
                        step.transliteration(lang),
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.48,
                          fontStyle: FontStyle.italic,
                          color: accent,
                        ),
                      ),
                    ],
                    if (_showMeaning) ...[
                      const SizedBox(height: 8),
                      Text(
                        step.meaning(lang),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.48,
                          color: ImameSheetTheme.mutedInk,
                        ),
                      ),
                    ],
                    if (stageIdx != null) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            widget.onStartBeadsStage(stageIdx);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ImameSheetTheme.ivoryInk,
                            backgroundColor: accent.withValues(alpha: 0.14),
                            side: BorderSide(
                              color: accent.withValues(alpha: 0.55),
                              width: 0.9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: Icon(
                            Icons.blur_circular_rounded,
                            size: 18,
                            color: accent,
                          ),
                          label: Text(
                            s.guidePullBeads,
                            style: const TextStyle(
                              fontFamily: 'Marcellus',
                              fontSize: 12.5,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ImameSheetTheme.ivoryInk,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(s.guidePrev, style: const TextStyle(fontSize: 12.5)),
                ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: const Color(0xFF0A0C10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 11,
                    ),
                  ),
                  onPressed: _index < steps.length - 1
                      ? () => _goTo(_index + 1)
                      : () {
                          widget.onStepChanged(0);
                          Navigator.of(context).pop();
                        },
                  child: Text(
                    _index < steps.length - 1 ? s.guideNext : s.guideFinish,
                    style: const TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 12.5,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
