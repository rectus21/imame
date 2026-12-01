import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import 'sheet_theme.dart';

/// "Geri Al" and "Sıfırla" capsule buttons shown next to the counter.
///
/// Reset keeps its two-step confirmation: the first tap arms it
/// ([resetArmed]), the second tap fires [onReset].
class ImameCounterActions extends StatelessWidget {
  const ImameCounterActions({
    super.key,
    required this.strings,
    required this.accentColor,
    required this.canUndo,
    required this.canReset,
    required this.resetArmed,
    required this.onUndo,
    required this.onReset,
    this.width = 96,
  });

  final AppStrings strings;
  final Color accentColor;
  final bool canUndo;
  final bool canReset;
  final bool resetArmed;
  final VoidCallback onUndo;
  final VoidCallback onReset;
  final double width;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CounterActionButton(
            icon: Icons.undo_rounded,
            label: s.undoButton,
            accentColor: accentColor,
            enabled: canUndo,
            onTap: onUndo,
          ),
          const SizedBox(height: 8),
          _CounterActionButton(
            icon: resetArmed ? Icons.check_rounded : Icons.refresh_rounded,
            label: resetArmed ? s.resetArmedLabel : s.resetButton,
            accentColor: accentColor,
            enabled: canReset,
            active: resetArmed,
            onTap: onReset,
          ),
        ],
      ),
    );
  }
}

/// Short explanation shown while the reset is armed.
class ResetArmedHint extends StatelessWidget {
  const ResetArmedHint({
    super.key,
    required this.strings,
    required this.total,
    required this.visible,
    required this.accentColor,
  });

  final AppStrings strings;
  final int total;
  final bool visible;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.topRight,
      child: visible
          ? Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                strings.resetArmedHint(total),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 11,
                  letterSpacing: 0.3,
                  color: accentColor,
                  shadows: const [
                    Shadow(color: Color(0xE6000000), blurRadius: 8),
                  ],
                ),
              ),
            )
          : const SizedBox(width: 0, height: 0),
    );
  }
}

class _CounterActionButton extends StatelessWidget {
  const _CounterActionButton({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
    this.enabled = true,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;
  final bool enabled;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? Colors.white.withValues(alpha: 0.28)
        : (active ? accentColor : ImameSheetTheme.ivoryInk);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: active
                  ? accentColor.withValues(alpha: 0.18)
                  : const Color(0xA0050608),
              border: Border.all(
                color: active
                    ? accentColor.withValues(alpha: 0.78)
                    : accentColor.withValues(alpha: enabled ? 0.34 : 0.14),
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 11.5,
                      letterSpacing: 0.4,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
