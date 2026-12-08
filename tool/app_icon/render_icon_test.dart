// Renders the launcher and Play Store icons from the bell mascot (lib/ui/bell.dart), so the icon
// always matches the in-app bell. Run after changing the bell or the icon colors:
//   flutter test tool/app_icon/render_icon_test.dart
// Writes:
//   android/app/src/main/res/mipmap-*/ic_launcher.png             (fallback, full icon)
//   android/app/src/main/res/mipmap-*/ic_launcher_foreground.png  (adaptive layer: bell only)
//   docs/release/play-icon-512.png                                (Play listing icon)
// The adaptive background color lives in res/values/ic_launcher_background.xml.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_app/ui/bell.dart';

/// Keep in sync with res/values/ic_launcher_background.xml.
const _top = Color(0xFF2F95FF);
const _bottom = Color(0xFF0062E0);

const _densities = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};

/// [full] = background + bell (legacy and Play icons); otherwise the bell alone on transparent,
/// sized for the adaptive icon's 66/108 safe zone.
Widget _icon({required bool full}) => MediaQuery(
  data: const MediaQueryData(disableAnimations: true), // bell at rest (t = 0)
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Container(
      decoration: full
          ? const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_top, _bottom]),
            )
          : null,
      alignment: Alignment.center,
      child: LayoutBuilder(
        builder: (_, box) => Padding(
          // The bell's drawing sits a little high in its square; nudge it down to look centred.
          padding: EdgeInsets.only(top: box.maxWidth * 0.03),
          child: Bell(size: box.maxWidth * (full ? 0.74 : 0.62)),
        ),
      ),
    ),
  ),
);

Future<void> _render(WidgetTester tester, {required bool full, required int px, required String path}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        key: key,
        child: SizedBox.square(dimension: 432, child: _icon(full: full)),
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
