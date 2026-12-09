// Renders the launcher and Play Store icons: the simple gold bell on the accent blue (bell_glyph.dart).
//   flutter test tool/app_icon/render_icon_test.dart
// Writes:
//   android/app/src/main/res/mipmap-*/ic_launcher.png             (fallback, full icon)
//   android/app/src/main/res/mipmap-*/ic_launcher_foreground.png  (adaptive layer + monochrome: bell only)
//   docs/release/play-icon-512.png                                (Play listing icon)
// The adaptive background lives in res/drawable/ic_launcher_background.xml.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bell_glyph.dart';

const _densities = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};

class _Icon extends CustomPainter {
  const _Icon({required this.full});

  /// Background + bell (legacy and Play icons); otherwise the bell alone on transparent. The
  /// adaptive layer is 108dp of which ~72dp shows, so its bell is drawn smaller to match.
  final bool full;

  @override
  void paint(Canvas canvas, Size size) =>
      paintBell(canvas, size, glyph: size.width * (full ? 0.62 : 0.44), bell: iconGold, bg: full ? iconBg : null);

  @override
  bool shouldRepaint(_Icon old) => old.full != full;
}

Future<void> _render(WidgetTester tester, {required bool full, required int px, required String path}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        key: key,
        child: SizedBox.square(dimension: 432, child: CustomPaint(painter: _Icon(full: full))),
      ),
    ),
  );
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: px / 432);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('render app icons', (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const res = 'android/app/src/main/res';
    for (final MapEntry(key: d, value: scale) in _densities.entries) {
      await _render(tester, full: true, px: (48 * scale).round(), path: '$res/mipmap-$d/ic_launcher.png');
      await _render(tester, full: false, px: (108 * scale).round(), path: '$res/mipmap-$d/ic_launcher_foreground.png');
    }
    await _render(tester, full: true, px: 512, path: 'docs/release/play-icon-512.png');
  });
}
