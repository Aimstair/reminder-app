/// Map pins, radius circles and styles for places (DS17) on MapLibre + OpenFreeMap: a round badge in
/// the place color with a white Phosphor icon, white ring and soft shadow; a count bubble; a green
/// "active now" dot. Pins are rendered to PNGs once and handed to the map as style images.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:reminder_core/reminder_core.dart';

import '../../ui/icons.dart';

class PinStyle {
  const PinStyle({
    required this.color,
    required this.icon,
    this.count = 0,
    this.live = false,
    this.faded = false,
    this.big = false,
  });
  final Color color;
  final PlaceIcon icon;
  final int count;
  final bool live;
  final bool faded;
  final bool big;

  /// Style-image name, unique per look.
  String get imageName => 'pin-${color.toARGB32()}-${icon.name}-$count-$live-$faded-$big';

  @override
  bool operator ==(Object other) =>
      other is PinStyle &&
      other.color == color &&
      other.icon == icon &&
      other.count == count &&
      other.live == live &&
      other.faded == faded &&
      other.big == big;

  @override
  int get hashCode => Object.hash(color, icon, count, live, faded, big);
}

final _cache = <(PinStyle, double), Uint8List>{};

/// A marker PNG for [style] at [dpr] (pins are 36 dp, 46 dp when [PinStyle.big]).
Future<Uint8List> placePinPng(PinStyle style, double dpr, Color success) async {
  final key = (style, dpr);
  final hit = _cache[key];
  if (hit != null) return hit;

  final d = style.big ? 46.0 : 36.0;
  const pad = 10.0; // room for the count bubble, dot and shadow
  final size = d + pad * 2;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(dpr);
  final center = Offset(size / 2, size / 2);
  final alpha = style.faded ? 0.5 : 1.0;

  canvas.drawCircle(
    center.translate(0, 2),
    d / 2,
    Paint()
      ..color = Colors.black.withValues(alpha: 0.25 * alpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  canvas.drawCircle(center, d / 2, Paint()..color = Colors.white.withValues(alpha: alpha));
  canvas.drawCircle(center, d / 2 - 2.5, Paint()..color = style.color.withValues(alpha: alpha));

  final glyph = placeIcon(style.icon, solid: true);
  final tp = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(glyph.codePoint),
      style: TextStyle(
        fontFamily: glyph.fontFamily,
        fontSize: d * 0.5,
        color: Colors.white.withValues(alpha: alpha),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));

  if (style.count > 1) {
    final c = center + Offset(d / 2 - 2, -d / 2 + 2);
    canvas.drawCircle(c, 9.5, Paint()..color = Colors.white);
    final t = TextPainter(
      text: TextSpan(
        text: '${style.count}',
        style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700, color: style.color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, c - Offset(t.width / 2, t.height / 2));
  }
  if (style.live) {
    final c = center + Offset(d / 2 - 4, d / 2 - 4);
    canvas.drawCircle(c, 7, Paint()..color = Colors.white);
    canvas.drawCircle(c, 5, Paint()..color = success);
  }

  final image = await recorder.endRecording().toImage((size * dpr).round(), (size * dpr).round());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return _cache[key] = bytes!.buffer.asUint8List();
}

/// S-19 search pin (DS17 look): a teardrop in [color] with a white ring, white center dot and soft
/// shadow; 34 × 46 dp, the tip at the bottom center marks the spot.
Future<Uint8List> searchPinPng(Color color, double dpr) async {
  const w = 34.0, h = 46.0, pad = 6.0; // pad: room for the shadow
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(dpr);
  final r = w / 2;
  final c = Offset(pad + r, pad + r);
  // Head circle plus two tangents meeting at the tip.
  final tip = Offset(pad + r, pad + h);
  final body = Path()
    ..moveTo(tip.dx, tip.dy)
    ..cubicTo(c.dx - r * 0.35, tip.dy - h * 0.18, c.dx - r, c.dy + r * 0.75, c.dx - r, c.dy)
    ..arcToPoint(Offset(c.dx + r, c.dy), radius: Radius.circular(r))
    ..cubicTo(c.dx + r, c.dy + r * 0.75, c.dx + r * 0.35, tip.dy - h * 0.18, tip.dx, tip.dy)
    ..close();
  canvas.drawPath(
    body.shift(const Offset(0, 2)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  canvas.drawPath(body, Paint()..color = Colors.white);
  final inner = Matrix4.identity()
    ..translateByDouble(c.dx, c.dy, 0, 1)
    ..scaleByDouble((r - 2.5) / r, (r - 2.5) / r, 1, 1)
    ..translateByDouble(-c.dx, -c.dy, 0, 1);
  canvas.drawPath(body.transform(inner.storage).shift(const Offset(0, -0.8)), Paint()..color = color);
  canvas.drawCircle(c, r * 0.36, Paint()..color = Colors.white);
  final size = Size(w + pad * 2, h + pad * 2);
  final image = await recorder.endRecording().toImage((size.width * dpr).round(), (size.height * dpr).round());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

/// DS17: a muted map so the colored pins carry the color — pale land, white roads, soft water, no POIs.
/// Built from one palette by docs/design/map-style/build-styles.mjs.
String mapStyleFor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? 'assets/map/style-dark.json' : 'assets/map/style-light.json';

/// The style's ground color (`ground` in build-styles.mjs), shown while the map loads so it fades in
/// instead of flashing blank.
Color mapGroundFor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1D1E22) : const Color(0xFFE9EBEF);

/// The point [dy] logical pixels below [p] on screen at [zoom] (negative: above). North-up maps only
/// (rotation and tilt are off on every place map). Exact Web Mercator, so a pin drawn off the map's
/// center can be converted to and from the camera target without padding (which MapLibre ignores for
/// most camera moves).
LatLng shiftedOnScreen(LatLng p, double dy, double zoom) {
  final world = 512 * math.pow(2, zoom);
  final lat = p.latitude * math.pi / 180;
  final y = (1 - math.log(math.tan(lat) + 1 / math.cos(lat)) / math.pi) / 2 * world + dy;
  final n = math.pi * (1 - 2 * y / world);
  final shifted = math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi;
  return LatLng(shifted, p.longitude);
}

/// Logical pixels per meter at [zoom] and [latitude] (MapLibre: 512-px world at zoom 0).
double pixelsPerMeter(double zoom, double latitude) =>
    512 * math.pow(2, zoom) / (40075016.686 * math.cos(latitude * math.pi / 180));

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// A [radius] m circle around [center] as a GeoJSON ring (lng, lat).
List<List<double>> _ring(double lat, double lng, double radius) => [
  for (var i = 0; i <= 64; i++)
    [
      lng + radius / (111320 * math.cos(lat * math.pi / 180)) * math.cos(i / 64 * 2 * math.pi),
      lat + radius / 110540 * math.sin(i / 64 * 2 * math.pi),
    ],
];

/// One place on the S-19 map: its pin and its radius circle.
typedef MapPlace = ({Place place, PinStyle pin, bool faded});

/// S-19 pins and radius circles as map layers. [install] after every style load (a theme change
/// reloads the style and drops them), then [show] whenever what they show changes.
class PlaceMapLayers {
  PlaceMapLayers(this.map, {required this.dpr, required this.success, required this.hitColor});
  final MapLibreMapController map;
  final double dpr;
  final Color success;
  final Color hitColor;
  final _images = <String>{};

  static const pinLayer = 'place-pins';

  Future<void> install() async {
    _images.clear();
    const empty = {'type': 'FeatureCollection', 'features': <Object>[]};
    await map.addGeoJsonSource('place-radii', empty);
    await map.addGeoJsonSource('place-pins', empty);
    // DS17 radius circle: place color at 13% fill, 1.5 dp edge at 60% (halved when paused).
    await map.addFillLayer(
      'place-radii',
      'place-radius-fill',
      const FillLayerProperties(fillColor: ['get', 'color'], fillOpacity: ['get', 'fill']),
      enableInteraction: false,
    );
    await map.addLineLayer(
      'place-radii',
      'place-radius-edge',
      const LineLayerProperties(lineColor: ['get', 'color'], lineOpacity: ['get', 'edge'], lineWidth: 1.5),
      enableInteraction: false,
    );
    // Pins are drawn at device pixels; Android hands them to the map at screen density, so no icon-size.
    await map.addSymbolLayer(
      'place-pins',
      pinLayer,
      const SymbolLayerProperties(iconImage: ['get', 'pin'], iconAllowOverlap: true, iconIgnorePlacement: true),
    );
    hit = null; // a new style starts with no annotations
    _hitImage = false;
  }

  /// S-19: the searched spot as a draggable teardrop pin (null clears it). Drags arrive on the
  /// controller's onFeatureDrag with [hit] as the annotation.
  Symbol? hit;
  var _hitImage = false;

  Future<void> showHit(LatLng? at) async {
    final old = hit;
    hit = null;
    if (old != null) await map.removeSymbol(old);
    if (at == null) return;
    if (!_hitImage) {
      await map.addImage('search-pin', await searchPinPng(hitColor, dpr));
      _hitImage = true;
    }
    hit = await map.addSymbol(
      SymbolOptions(geometry: at, iconImage: 'search-pin', iconAnchor: 'bottom', draggable: true),
    );
  }

  Future<void> show(List<MapPlace> places) async {
    for (final p in places) {
      if (_images.add(p.pin.imageName)) await map.addImage(p.pin.imageName, await placePinPng(p.pin, dpr, success));
    }
    await map.setGeoJsonSource('place-radii', {
      'type': 'FeatureCollection',
      'features': [
        for (final p in places)
          {
            'type': 'Feature',
            'id': p.place.id,
            'properties': {'color': _hex(p.pin.color), 'fill': p.faded ? 0.06 : 0.13, 'edge': p.faded ? 0.3 : 0.6},
            'geometry': {
              'type': 'Polygon',
              'coordinates': [_ring(p.place.latitude, p.place.longitude, p.place.radiusMeters.toDouble())],
            },
          },
      ],
    });
    await map.setGeoJsonSource('place-pins', {
      'type': 'FeatureCollection',
      'features': [
        for (final p in places)
          {
            'type': 'Feature',
            'id': p.place.id,
            'properties': {'pin': p.pin.imageName},
            'geometry': {
              'type': 'Point',
              'coordinates': [p.place.longitude, p.place.latitude],
            },
          },
      ],
    });
  }
}

/// A radius circle drawn over a map whose camera is centered on the place (S-24 picker, S-30 snapshot).
class RadiusOverlay extends StatelessWidget {
  const RadiusOverlay({super.key, required this.color, required this.radiusPx, this.faded = false});
  final Color color;
  final double radiusPx;
  final bool faded;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: radiusPx * 2,
      height: radiusPx * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: faded ? 0.06 : 0.13),
        border: Border.all(color: color.withValues(alpha: faded ? 0.3 : 0.6), width: 1.5),
      ),
    ),
  );
}

/// A pin as a widget (same look as the map pins): the S-24 center pin (46 dp), the S-30 snapshot.
class PlacePinBadge extends StatelessWidget {
  const PlacePinBadge({super.key, required this.color, required this.icon, this.size = 46});
  final Color color;
  final PlaceIcon icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2.5),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))],
    ),
    child: Icon(placeIcon(icon, solid: true), color: Colors.white, size: size / 2),
  );
}
