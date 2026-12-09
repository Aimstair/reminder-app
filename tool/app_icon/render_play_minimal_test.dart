// Renders minimalist (Apple-style) variants of the Play Store icon: a plain bell glyph, no face.
//   flutter test tool/app_icon/render_play_minimal_test.dart
// Writes docs/release/icon-options/play-icon-minimal-<variant>.png (512×512, Play listing size).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bell_glyph.dart';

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

class _IconPainter extends CustomPainter {
  const _IconPainter(this.v);
  final _Variant v;

  @override
  void paint(Canvas canvas, Size size) =>
      paintBell(canvas, size, glyph: size.width * 0.62, bell: v.bell, bg: v.bg, tilt: v.tilt, shadow: v.shadow);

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
