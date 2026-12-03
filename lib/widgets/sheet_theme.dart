import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/tesbih_theme.dart';

/// Shared soft-premium editorial styling aligned with "Nefes Halkası + Şampanya & Fildişi".
abstract final class ImameSheetTheme {
  static const Color ivoryInk = Color(0xFFF3EDE3);
  static const Color mutedInk = Color(0xFFAFA79B);
  static const Color sheetFill = Color(0xD80A0C10);

  /// Vaul-style spring-like deceleration curve for sheets and backdrop scale.
  static const Curve drawerCurve = Cubic(0.32, 0.72, 0.0, 1.0);

  static const AnimationStyle sheetAnimationStyle = AnimationStyle(
    duration: Duration(milliseconds: 360),
    // Kept short: while a sheet animates out its modal barrier still absorbs
    // pointers, so a long exit makes the next tap after closing look "lost".
    reverseDuration: Duration(milliseconds: 160),
    curve: drawerCurve,
    reverseCurve: Curves.easeInCubic,
  );

  static Future<T?> showFrostedModalSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    Color? barrierColor,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.36),
      isScrollControlled: true,
      enableDrag: enableDrag,
      useSafeArea: true,
      sheetAnimationStyle: sheetAnimationStyle,
      builder: builder,
    );
  }

  static Color softAccent(TesbihTheme theme) =>
      Color.lerp(theme.inkAccent, const Color(0xFFE4D3B3), 0.48)!;

  static Widget grabHandle() {
    return Center(
      child: Container(
        width: 36,
        height: 3.5,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  static Widget wrapFrostedSheet({
    required Widget child,
    required Color accent,
    BoxConstraints? constraints,
    EdgeInsetsGeometry? padding,
  }) {
    Widget body = Container(
      constraints: constraints,
      decoration: BoxDecoration(
        color: sheetFill,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.20), width: 0.8),
          left: BorderSide(color: accent.withValues(alpha: 0.20), width: 0.8),
          right: BorderSide(color: accent.withValues(alpha: 0.20), width: 0.8),
        ),
      ),
      padding: padding,
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: body,
      ),
    );
  }
}
