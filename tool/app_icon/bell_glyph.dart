// The app icon's bell (the user's chosen "simple" look, 2026-12-09): a plain gold bell glyph on the
// accent-blue gradient. Shared by the launcher/Play icon renderer and the icon-options renderer.
// The splash bell (android/app/src/main/res/drawable/splash_bell.xml) uses the same shape.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Icon background, top → bottom. Keep in sync with res/drawable/ic_launcher_background.xml.
const iconBg = [Color(0xFF2F95FF), Color(0xFF0062E0)];

/// Bell fill, top → bottom.
const iconGold = [Color(0xFFFFD25A), Color(0xFFFFA81F)];

/// Bell glyph in a square of side [s]: dome + flared skirt, rounded rim, clapper, top knob.
Path bellGlyph(double s) {
  Offset p(double x, double y) => Offset(x * s, y * s);
  final body = Path()
    ..moveTo(0.17 * s, 0.71 * s)
    ..cubicTo(0.25 * s, 0.63 * s, 0.26 * s, 0.55 * s, 0.26 * s, 0.45 * s)
    ..cubicTo(0.26 * s, 0.28 * s, 0.36 * s, 0.18 * s, 0.50 * s, 0.18 * s)
    ..cubicTo(0.64 * s, 0.18 * s, 0.74 * s, 0.28 * s, 0.74 * s, 0.45 * s)
    ..cubicTo(0.74 * s, 0.55 * s, 0.75 * s, 0.63 * s, 0.83 * s, 0.71 * s)
    ..close();
  return Path()
    ..addPath(body, Offset.zero)
    ..addRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(0.14 * s, 0.68 * s, 0.86 * s, 0.76 * s), Radius.circular(0.04 * s)),
    )
    ..addOval(Rect.fromCircle(center: p(0.50, 0.79), radius: 0.075 * s))
    ..addOval(Rect.fromCircle(center: p(0.50, 0.165), radius: 0.05 * s));
}

/// Paints the bell glyph [glyph] wide, centred in [size] (nudged down a touch to look optically
/// centred), with a soft shadow; [bg] fills the square first when given.
void paintBell(
  Canvas canvas,
  Size size, {
  required double glyph,
  required List<Color> bell,
  List<Color>? bg,
  double tilt = 0,
  double shadow = 0.22,
}) {
  final s = size.width;
  if (bg != null) {
    canvas.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, s), bg));
  }
  final g = glyph;
  canvas.save();
  canvas.translate(s / 2, s / 2 + s * 0.015);
  canvas.rotate(tilt);
  canvas.translate(-g / 2, -g / 2);
  final path = bellGlyph(g);
  if (shadow > 0) {
    canvas.drawPath(
      path.shift(Offset(0, g * 0.035)),
      Paint()
        ..color = Colors.black.withValues(alpha: shadow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, g * 0.035),
    );
  }
  canvas.drawPath(path, Paint()..shader = ui.Gradient.linear(Offset(0, g * 0.12), Offset(0, g * 0.86), bell));
  canvas.restore();
}
