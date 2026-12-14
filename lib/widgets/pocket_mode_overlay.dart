import 'dart:async';

import 'package:flutter/material.dart';

/// Pure `#000000` OLED blackout overlay ("Cep Modu") for eyes-free dhikr counting
/// in pockets, transit, or darkened rooms.
class PocketModeOverlay extends StatefulWidget {
  const PocketModeOverlay({
    super.key,
    required this.count,
    required this.beadMode,
    required this.round,
    required this.roundUnit,
    required this.title,
    required this.hintTap,
    required this.hintExit,
    required this.onCountTap,
    required this.onExit,
  });

  final int count;
  final int beadMode;
  final int round;
  final String roundUnit;
  final String title;
  final String hintTap;
  final String hintExit;
  final VoidCallback onCountTap;
  final VoidCallback onExit;

  @override
  State<PocketModeOverlay> createState() => _PocketModeOverlayState();
}

class _PocketModeOverlayState extends State<PocketModeOverlay> {
  bool _whisperBright = false;
  Timer? _fadeTimer;

  @override
  void didUpdateWidget(covariant PocketModeOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count || oldWidget.round != widget.round) {
      _pulseWhisper();
    }
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    super.dispose();
  }

  void _pulseWhisper() {
    _fadeTimer?.cancel();
    if (!_whisperBright) {
      setState(() => _whisperBright = true);
    }
    _fadeTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() => _whisperBright = false);
      }
    });
  }

  void _handleTap() {
    _pulseWhisper();
    widget.onCountTap();
  }

  @override
  Widget build(BuildContext context) {
    final counterOpacity = _whisperBright ? 0.28 : 0.14;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ColoredBox(
      color: Colors.black,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        onLongPress: widget.onExit,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 14,
                right: 18,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: widget.onExit,
                  onDoubleTap: widget.onExit,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.lock_open_rounded,
                      size: 18,
                      color: const Color(0xFFF3EDE3).withValues(alpha: 0.20),
                    ),
                  ),
                ),
              ),
              Center(
                child: AnimatedOpacity(
                  opacity: counterOpacity,
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontFamily: 'Marcellus',
                          fontSize: 10.5,
                          letterSpacing: 2.0,
                          color: Color(0xFFE4D3B3),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${widget.count}',
                            style: const TextStyle(
                              fontFamily: 'CormorantGaramond',
                              fontSize: 54,
                              height: 0.95,
                              color: Color(0xFFF3EDE3),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '/ ${widget.beadMode}',
                            style: const TextStyle(
                              fontFamily: 'Marcellus',
                              fontSize: 13,
                              letterSpacing: 1.4,
                              color: Color(0xFFAFA79B),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      if (widget.round > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${widget.round} ${widget.roundUnit}',
                          style: const TextStyle(
                            fontFamily: 'Marcellus',
                            fontSize: 10,
                            letterSpacing: 1.6,
                            color: Color(0xFFAFA79B),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Text(
                    '${widget.hintTap}  ·  ${widget.hintExit}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 9.5,
                      letterSpacing: 1.6,
                      color: const Color(0xFFF3EDE3).withValues(alpha: 0.22),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
