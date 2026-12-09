import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_app/services/pro_store.dart';
import 'package:reminder_app/ui/themes.dart';

void main() {
  group('PRO-6 ladder', () {
    test('PRO-6 parses the server answer', () {
      final l = Ladder.parse({'step': 1, 'priceUsd': 2.99, 'nextPriceUsd': 3.99, 'spotsLeft': 7, 'stepSize': 25})!;
      expect(l.spotsLeft, 7);
      expect(l.stepSize, 25);
      expect(l.showSpots, isTrue);
    });

    test('PRO-6 hides the line when the step is full or at the regular price', () {
      expect(
        Ladder.parse({'priceUsd': 2.99, 'nextPriceUsd': 3.99, 'spotsLeft': 0, 'stepSize': 25})!.showSpots,
        isFalse,
      );
      expect(
        Ladder.parse({'priceUsd': 9.99, 'nextPriceUsd': 9.99, 'spotsLeft': 5, 'stepSize': 25})!.showSpots,
        isFalse,
      );
      expect(Ladder.parse({'priceUsd': 9.99, 'spotsLeft': 5, 'stepSize': 25})!.showSpots, isFalse);
    });

    test('PRO-6 a broken answer shows nothing', () {
      expect(Ladder.parse(null), isNull);
      expect(Ladder.parse('oops'), isNull);
      expect(Ladder.parse({'spotsLeft': '7', 'stepSize': 25}), isNull);
      expect(Ladder.parse({'spotsLeft': 7, 'stepSize': 0}), isNull);
      expect(Ladder.parse({'spotsLeft': 99, 'stepSize': 25, 'priceUsd': 1, 'nextPriceUsd': 2})!.spotsLeft, 25);
    });
  });

  group('PRO-5 prices', () {
    test('PRO-5 crosses out only a real, different regular price', () {
      expect(const ProStoreState(price: r'$2.99', regularPrice: r'$9.99').crossedOut, r'$9.99');
      expect(const ProStoreState(price: r'$9.99', regularPrice: r'$9.99').crossedOut, isNull);
      expect(const ProStoreState(price: r'$2.99').crossedOut, isNull);
    });
  });

  group('THM-6 theme of the season', () {
    test('THM-6 picks by date', () {
      expect(seasonTheme(DateTime(2026, 12, 1)), ThemeId.christmas);
      expect(seasonTheme(DateTime(2027, 1, 6)), ThemeId.christmas);
      expect(seasonTheme(DateTime(2027, 1, 7)), ThemeId.medieval);
      expect(seasonTheme(DateTime(2027, 3, 15)), ThemeId.sakura);
      expect(seasonTheme(DateTime(2027, 4, 30)), ThemeId.sakura);
      expect(seasonTheme(DateTime(2027, 3, 14)), ThemeId.medieval);
      expect(seasonTheme(DateTime(2027, 5, 1)), ThemeId.ocean);
      expect(seasonTheme(DateTime(2027, 6, 14)), ThemeId.ocean);
      expect(seasonTheme(DateTime(2027, 6, 15)), ThemeId.nightSky);
      expect(seasonTheme(DateTime(2027, 8, 31)), ThemeId.nightSky);
      expect(seasonTheme(DateTime(2027, 9, 1)), ThemeId.autumn);
      expect(seasonTheme(DateTime(2027, 11, 30)), ThemeId.autumn);
    });
  });
}
