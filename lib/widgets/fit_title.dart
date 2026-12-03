import 'package:flutter/material.dart';

/// Dhikr title: one line if it fits, otherwise wraps at word boundaries onto
/// at most two lines (shrinking to 90% only if needed), ellipsizing the end of
/// the second line when it still does not fit.
class FitTitle extends StatelessWidget {
  const FitTitle({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  static const double baseSize = 12.0;
  static const double baseSpacing = 1.3;

  TextStyle _style(double scale, {bool multi = false}) => TextStyle(
        fontFamily: 'Marcellus',
        fontSize: baseSize * scale,
        letterSpacing: baseSpacing * scale,
        height: multi ? 1.15 : null,
        color: color,
        shadows: const [
          Shadow(color: Color(0xCC000000), blurRadius: 10, offset: Offset(0, 1)),
        ],
      );

  bool _exceeds(double width, double scale, int maxLines) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: _style(scale, multi: maxLines > 1)),
      maxLines: maxLines,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    return tp.didExceedMaxLines;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        var lines = 1;
        var scale = 1.0;
        if (w.isFinite && _exceeds(w, 1.0, 1)) {
          if (text.trim().contains(' ')) {
            lines = 2;
            if (_exceeds(w, 1.0, 2)) scale = 0.9;
          } else {
            // A single long word cannot wrap at a word boundary: keep the
            // classic one-line look (shrink up to 80%, then ellipsize).
            final tp = TextPainter(
              text: TextSpan(text: text, style: _style(1.0)),
              maxLines: 1,
              textDirection: TextDirection.ltr,
            )..layout();
            scale = (w / tp.width).clamp(0.8, 1.0);
          }
        }
        return Text(
          text,
          maxLines: lines,
          softWrap: lines > 1,
          overflow: TextOverflow.ellipsis,
          style: _style(scale, multi: lines > 1),
        );
      },
    );
  }
}
