import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import 'sheet_theme.dart';

enum QuickBarTab { zikir, studio, stats, settings }

/// Always-visible slim quick-access bar under the tasbeeh:
/// Zikir, Atölye, İstatistik, Ayarlar. OLED dark with a gold accent.
///
/// The bar is hit-opaque so touches on it never reach the counting canvas.
class ImameQuickBar extends StatelessWidget {
  const ImameQuickBar({
    super.key,
    required this.strings,
    required this.accentColor,
    required this.onZikir,
    required this.onStudio,
    required this.onStats,
    required this.onSettings,
    this.active = QuickBarTab.zikir,
  });

  final AppStrings strings;
  final Color accentColor;
  final VoidCallback onZikir;
  final VoidCallback onStudio;
  final VoidCallback onStats;
  final VoidCallback onSettings;
  final QuickBarTab active;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    // A plain opaque Listener swallows hit tests without joining the gesture
    // arena, so it can never compete with the items' own tap recognisers.
    return Listener(
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 58,
        child: Padding(
          padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                _QuickBarItem(
                  icon: Icons.blur_circular_rounded,
                  label: s.quickZikir,
                  selected: active == QuickBarTab.zikir,
                  accentColor: accentColor,
                  onTap: onZikir,
                ),
                _QuickBarItem(
                  icon: Icons.handyman_outlined,
                  label: s.quickStudio,
                  selected: active == QuickBarTab.studio,
                  accentColor: accentColor,
                  onTap: onStudio,
                ),
                _QuickBarItem(
                  icon: Icons.bar_chart_rounded,
                  label: s.quickStats,
                  selected: active == QuickBarTab.stats,
                  accentColor: accentColor,
                  onTap: onStats,
                ),
                _QuickBarItem(
                  icon: Icons.settings_outlined,
                  label: s.quickSettings,
                  selected: active == QuickBarTab.settings,
                  accentColor: accentColor,
                  onTap: onSettings,
                ),
              ],
            ),
        ),
      ),
    );
  }
}

class _QuickBarItem extends StatefulWidget {
  const _QuickBarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  State<_QuickBarItem> createState() => _QuickBarItemState();
}

class _QuickBarItemState extends State<_QuickBarItem> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final fg = widget.selected ? widget.accentColor : ImameSheetTheme.ivoryInk;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 100),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: widget.selected
                  ? widget.accentColor.withValues(alpha: 0.15)
                  : Colors.transparent,
              border: Border.all(
                color: widget.selected
                    ? widget.accentColor.withValues(alpha: 0.62)
                    : Colors.transparent,
                width: 0.9,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.icon,
                  size: 20,
                  color: fg.withValues(alpha: widget.selected ? 1 : 0.9),
                  shadows: const [
                    Shadow(color: Color(0xE6000000), blurRadius: 8),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Marcellus',
                    fontSize: 10.5,
                    letterSpacing: 0.4,
                    color: fg.withValues(alpha: widget.selected ? 1 : 0.9),
                    shadows: const [
                      Shadow(color: Color(0xE6000000), blurRadius: 8),
                    ],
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
