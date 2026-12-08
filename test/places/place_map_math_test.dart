import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:reminder_app/features/places/place_pin.dart';

void main() {
  group('S-24 picker pin ↔ camera target', () {
    test('shifting down then up returns the same spot', () {
      for (final p in const [LatLng(10.3157, 123.8854), LatLng(40.674, -73.979), LatLng(-33.86, 151.21)]) {
        for (final zoom in const [3.0, 12.0, 15.0, 18.0]) {
          final back = shiftedOnScreen(shiftedOnScreen(p, 210, zoom), -210, zoom);
          expect(back.latitude, closeTo(p.latitude, 1e-9));
          expect(back.longitude, p.longitude);
        }
      }
    });

    test('a shift down is south by the on-screen distance', () {
      const p = LatLng(10.3157, 123.8854);
      const zoom = 15.0;
      final down = shiftedOnScreen(p, 100, zoom);
      expect(down.latitude, lessThan(p.latitude));
      // 100 px at this zoom and latitude, in meters (≈ 111.2 km per degree of latitude).
      final meters = (p.latitude - down.latitude) * 111195;
      expect(meters, closeTo(100 / pixelsPerMeter(zoom, p.latitude), 0.5));
    });
  });
}
