import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// Where the undo / reset icons live. Switch by changing one constant.
enum UndoResetPlacement { leftColumn, underCounter }

/// Round "Geri Al" and "Sıfırla" icon buttons, styled like the other HUD orbs
/// and meant to sit in the left button column.
///
/// Reset keeps its two-step confirmation: the first tap arms it
/// ([resetArmed]) and shows a small balloon next to the icon, the second tap
/// fires [onReset].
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
    this.total = 0,
    this.hintVisible = true,
    this.size = 34,
    this.balloonOnLeft = false,
  });

  final AppStrings strings;
  final Color accentColor;
  final bool canUndo;
  final bool canReset;
  final bool resetArmed;
  final VoidCallback onUndo;
  final VoidCallback onReset;
  final int total;
  final bool hintVisible;
  final double size;

  /// Open the reset balloon towards the left (when the icons sit on the right).
  final bool balloonOnLeft;

  static const Color _warn = Color(0xFFE58B6E);

  @override
  Widget build(BuildContext context) {
    final s = strings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          balloonOnLeft ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        _OrbAction(
          icon: Icons.undo_rounded,
          label: s.undoButton,
          size: size,
          accentColor: accentColor,
          enabled: canUndo,
          onTap: onUndo,
        ),
        const SizedBox(height: 8),
        Stack(
          clipBehavior: Clip.none,
          children: [
            _OrbAction(
              icon: Icons.restart_alt_rounded,
              label: resetArmed ? s.resetArmedLabel : s.resetButton,
              size: size,
              accentColor: resetArmed ? _warn : accentColor,
              enabled: canReset,
              active: resetArmed,
              onTap: onReset,
            ),
            Positioned(
              left: balloonOnLeft ? null : size + 8,
              right: balloonOnLeft ? size + 8 : null,
              top: 0,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: resetArmed && hintVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Container(
                    width: 84,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xD9050608),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _warn.withValues(alpha: 0.6),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      s.resetArmedHint(total),
                      style: const TextStyle(
                        fontFamily: 'Marcellus',
                        fontSize: 10,
                        height: 1.2,
                        letterSpacing: 0.2,
                        color: Color(0xFFF3EDE3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OrbAction extends StatelessWidget {
  const _OrbAction({
    required this.icon,
    required this.label,
    required this.size,
    required this.accentColor,
    required this.onTap,
    this.enabled = true,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final double size;
  final Color accentColor;
  final VoidCallback onTap;
  final bool enabled;
  final bool active;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFFF3EDE3);
    final fg = !enabled
        ? ink.withValues(alpha: 0.28)
        : (active ? accentColor : ink.withValues(alpha: 0.85));
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: ClipOval(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? accentColor.withValues(alpha: 0.18)
                      : const Color(0x780B0D11),
                  border: Border.all(
                    color: active
                        ? accentColor.withValues(alpha: 0.85)
                        : Colors.white
                            .withValues(alpha: enabled ? 0.10 : 0.05),
                    width: active ? 1.2 : 0.8,
                  ),
                ),
                child: Icon(icon, size: size * 0.47, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
