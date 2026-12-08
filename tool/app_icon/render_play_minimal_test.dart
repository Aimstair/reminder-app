// Renders minimalist (Apple-style) variants of the Play Store icon: a plain bell glyph, no face.
//   flutter test tool/app_icon/render_play_minimal_test.dart
// Writes docs/release/icon-options/play-icon-minimal-<variant>.png (512×512, Play listing size).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

class _Variant {
  const _Variant(this.name, {required this.bg, required this.bell, this.tilt = 0, this.shadow = 0.22});
  final String name;
  final List<Color> bg; // top → bottom
  final List<Color> bell; // top → bottom
  final double tilt; // radians
  final double shadow; // shadow opacity
}

const _variants = [
  _Variant('blue-white', bg: [Color(0xFF2F95FF), Color(0xFF0062E0)], bell: [Colors.white, Color(0xFFE8F1FF)]),
  _Variant(
    'blue-white-tilt',
    bg: [Color(0xFF2F95FF), Color(0xFF0062E0)],
    bell: [Colors.white, Color(0xFFE8F1FF)],
    tilt: -0.21,
  ),
  _Variant(
    'white-gold',
    bg: [Colors.white, Color(0xFFF1F3F7)],
    bell: [Color(0xFFFFC53D), Color(0xFFFF9F0A)],
    shadow: 0.16,
  ),
  _Variant('blue-gold', bg: [Color(0xFF2F95FF), Color(0xFF0062E0)], bell: [Color(0xFFFFD25A), Color(0xFFFFA81F)]),
];

/// Bell glyph in a unit square: dome + flared skirt, rounded rim, clapper, top knob.
Path _bell(double s) {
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

class _IconPainter extends CustomPainter {
  const _IconPainter(this.v);
  final _Variant v;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final full = Offset.zero & size;
    canvas.drawRect(full, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, s), v.bg));

    // Glyph occupies the middle ~62%, nudged down a touch so it reads optically centred.
    final g = s * 0.62;
    canvas.save();
    canvas.translate(s / 2, s / 2 + s * 0.015);
    canvas.rotate(v.tilt);
    canvas.translate(-g / 2, -g / 2);
    final bell = _bell(g);

    // Soft drop shadow beneath the glyph.
    canvas.drawPath(
      bell.shift(Offset(0, g * 0.035)),
      Paint()
        ..color = Colors.black.withValues(alpha: v.shadow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, g * 0.035),
    );
    canvas.drawPath(bell, Paint()..shader = ui.Gradient.linear(Offset(0, g * 0.12), Offset(0, g * 0.86), v.bell));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.v != v;
}

void main() {
  testWidgets('render minimalist play icons', (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final v in _variants) {
      final key = GlobalKey();
      await tester.pumpWidget(
        Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox.square(dimension: 512, child: CustomPaint(painter: _IconPainter(v))),
          ),
        ),
      );
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('docs/release/icon-options/play-icon-minimal-${v.name}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });
}
