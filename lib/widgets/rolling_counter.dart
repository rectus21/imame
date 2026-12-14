import 'package:flutter/material.dart';

/// NumberFlow-style direction-aware vertical rolling integer counter.
///
/// Renders the whole integer in a single [Text] widget (no digit splitting)
/// so semantic labels and widget text lookups remain intact.
class RollingCounter extends StatefulWidget {
  const RollingCounter({
    super.key,
    required this.value,
    required this.style,
    this.duration = const Duration(milliseconds: 210),
    this.curve = Curves.easeOutCubic,
    this.slideFraction = 0.52,
    this.textAlign = TextAlign.center,
  });

  final int value;
  final TextStyle style;
  final Duration duration;
  final Curve curve;
  final double slideFraction;
  final TextAlign textAlign;

  @override
  State<RollingCounter> createState() => _RollingCounterState();
}

class _RollingCounterState extends State<RollingCounter> {
  int _direction = 1; // +1 = rolling forward/up, -1 = rolling backward/down

  @override
  void didUpdateWidget(covariant RollingCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      // Forward wrap applies only on completing a 33- or 99-bead round (32->0 / 98->0);
      // manual resets from intermediate values (e.g. 15->0) roll downward.
      final isForwardWrap =
          widget.value == 0 && (oldWidget.value == 32 || oldWidget.value == 98);
      _direction = (widget.value > oldWidget.value || isForwardWrap) ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final effectiveDuration = disableAnimations ? Duration.zero : widget.duration;

    return ClipRect(
      child: AnimatedSwitcher(
        duration: effectiveDuration,
        switchInCurve: widget.curve,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          );
        },
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == ValueKey<int>(widget.value);
          final beginOffset = Offset(
            0,
            isIncoming
                ? _direction * widget.slideFraction
                : -_direction * widget.slideFraction,
          );
          final offsetAnimation = Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(animation);

          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: offsetAnimation,
              child: child,
            ),
          );
        },
        child: Text(
          '${widget.value}',
          key: ValueKey<int>(widget.value),
          style: widget.style.copyWith(
            fontFeatures: [
              ...?widget.style.fontFeatures,
              if (!(widget.style.fontFeatures
                      ?.contains(const FontFeature.tabularFigures()) ??
                  false))
                const FontFeature.tabularFigures(),
            ],
          ),
          textAlign: widget.textAlign,
        ),
      ),
    );
  }
}
