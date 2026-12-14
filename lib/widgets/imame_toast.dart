import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'sheet_theme.dart';

enum ImameToastTone { accent, neutral, error }

/// Sonner-inspired frosted champagne-glass top capsule toast.
///
/// Only one toast is visible at a time; showing a new toast dismisses any
/// active toast immediately so notifications never stack.
abstract final class ImameToast {
  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;
  static GlobalKey<_ImameToastBannerState>? _bannerKey;

  static bool get isVisible => _activeEntry != null;

  static void show(
    BuildContext context, {
    required String message,
    required Color accentColor,
    IconData? icon,
    ImameToastTone tone = ImameToastTone.accent,
    Duration? duration,
  }) {
    dismiss(immediate: true);

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final effectiveDuration = duration ??
        (tone == ImameToastTone.error
            ? const Duration(milliseconds: 3000)
            : const Duration(milliseconds: 2200));

    final key = GlobalKey<_ImameToastBannerState>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ImameToastBanner(
        key: key,
        message: message,
        accentColor: accentColor,
        icon: icon,
        tone: tone,
        onDismiss: () => dismiss(),
        onExited: () {
          if (entry.mounted) {
            entry.remove();
          }
          if (identical(_activeEntry, entry)) {
            _activeEntry = null;
          }
          if (identical(_bannerKey, key)) {
            _bannerKey = null;
          }
        },
      ),
    );

    _activeEntry = entry;
    _bannerKey = key;
    overlay.insert(entry);
    _dismissTimer = Timer(effectiveDuration, dismiss);
  }

  static void dismiss({bool immediate = false}) {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    final entry = _activeEntry;
    final banner = _bannerKey?.currentState;
    _activeEntry = null;
    _bannerKey = null;

    if (!immediate && banner != null && entry != null && entry.mounted) {
      banner.dismissAnimated();
      return;
    }
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}

class _ImameToastBanner extends StatefulWidget {
  const _ImameToastBanner({
    super.key,
    required this.message,
    required this.accentColor,
    required this.icon,
    required this.tone,
    required this.onDismiss,
    required this.onExited,
  });

  final String message;
  final Color accentColor;
  final IconData? icon;
  final ImameToastTone tone;
  final VoidCallback onDismiss;
  final VoidCallback onExited;

  @override
  State<_ImameToastBanner> createState() => _ImameToastBannerState();
}

class _ImameToastBannerState extends State<_ImameToastBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  double _dragOffsetY = 0.0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 170),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: ImameSheetTheme.drawerCurve,
      reverseCurve: Curves.easeInCubic,
    );
    _opacity = curved;
    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(curved);
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _controller.duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 240);
    _controller.reverseDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 170);
    if (reduceMotion &&
        !_closing &&
        _controller.status == AnimationStatus.forward) {
      _controller.value = 1.0;
    }
  }

  Future<void> dismissAnimated() async {
    if (_closing || !mounted) return;
    _closing = true;
    await _controller.reverse();
    if (mounted) {
      widget.onExited();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = switch (widget.tone) {
      ImameToastTone.error => const Color(0xFFE07A7A).withValues(alpha: 0.48),
      ImameToastTone.accent => widget.accentColor.withValues(alpha: 0.38),
      ImameToastTone.neutral => Colors.white.withValues(alpha: 0.18),
    };
    final iconColor = switch (widget.tone) {
      ImameToastTone.error => const Color(0xFFE07A7A),
      ImameToastTone.accent => widget.accentColor,
      ImameToastTone.neutral => ImameSheetTheme.mutedInk,
    };

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Material(
            type: MaterialType.transparency,
            child: SlideTransition(
              position: _slide,
              child: FadeTransition(
                opacity: _opacity,
                child: ScaleTransition(
                  scale: _scale,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onDismiss,
                    onVerticalDragUpdate: (details) {
                      _dragOffsetY += details.delta.dy;
                      if (_dragOffsetY <= -18.0) {
                        widget.onDismiss();
                      }
                    },
                    onVerticalDragEnd: (details) {
                      if ((details.primaryVelocity ?? 0) < -180) {
                        widget.onDismiss();
                      }
                      _dragOffsetY = 0.0;
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              color: ImameSheetTheme.sheetFill,
                              border: Border.all(
                                color: borderColor,
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.icon != null) ...[
                                  Icon(
                                    widget.icon,
                                    size: 15,
                                    color: iconColor,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: Text(
                                    widget.message,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Marcellus',
                                      fontSize: 11.5,
                                      letterSpacing: 0.8,
                                      color: ImameSheetTheme.ivoryInk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
