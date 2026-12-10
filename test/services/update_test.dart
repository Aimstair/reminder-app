import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_app/app/update_provider.dart';

void main() {
  test('UPD-1 no update, or an unexpected answer from Play, shows nothing', () {
    expect(updateBannerFor('none', {}), isNull);
    expect(updateBannerFor('available:', {}), isNull);
    expect(updateBannerFor('garbage', {}), isNull);
  });

  test('UPD-2 a newer version shows the Update banner with its version code', () {
    expect(updateBannerFor('available:7', {}), const UpdateAvailable(7));
  });

  test('UPD-2 a version closed with ✕ stays hidden; a later one shows again', () {
    expect(updateBannerFor('available:7', {'7'}), isNull);
    expect(updateBannerFor('available:8', {'7'}), const UpdateAvailable(8));
  });

  test('UPD-3 a downloaded update always shows Restart, even if that version was closed', () {
    expect(updateBannerFor('downloaded', {'7'}), const UpdateReady());
  });
}
