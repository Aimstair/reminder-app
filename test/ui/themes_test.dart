import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_app/app/pro_providers.dart';
import 'package:reminder_app/ui/bell.dart';
import 'package:reminder_app/ui/theme.dart';
import 'package:reminder_app/ui/themes.dart';
import 'package:reminder_app/ui/tokens.dart';

void main() {
  test('THM-1 unknown or missing theme names fall back to Classic', () {
    expect(ThemeId.parse(null), ThemeId.classic);
    expect(ThemeId.parse('vaporwave'), ThemeId.classic);
    expect(ThemeId.parse('nightSky'), ThemeId.nightSky);
    expect(ThemeId.classic.isPro, isFalse);
    expect(ThemeId.values.where((t) => t.isPro), hasLength(4));
  });

  test('THM-1 Ocean and Autumn are free, with their own scene, costume and particles', () {
    for (final (id, costume, particle) in [
      (ThemeId.ocean, Costume.sailor, Particle.bubbles),
      (ThemeId.autumn, Costume.beanie, Particle.leaves),
    ]) {
      expect(id.isPro, isFalse);
      final art = buildTheme(Brightness.dark, id).extension<ThemeArt>()!;
      expect(art.themed, isTrue);
      expect(art.sceneAsset, 'assets/themes/${id.name}-dark.png');
      expect(art.costume, costume);
      expect(art.particle, particle);
    }
  });

  test('THM-2 Night Sky is dark even in the light theme', () {
    final t = buildTheme(Brightness.light, ThemeId.nightSky);
    expect(t.brightness, Brightness.dark);
    expect(t.extension<ThemeArt>()!.dark, isTrue);
  });

  test('THM-3 a theme re-colors the app but keeps type colors', () {
    final plain = buildTheme(Brightness.light).extension<AppColors>()!;
    final xmas = buildTheme(Brightness.light, ThemeId.christmas).extension<AppColors>()!;
    expect(xmas.accent, isNot(plain.accent));
    expect(xmas.bgGrouped, isNot(plain.bgGrouped));
    expect(xmas.task, plain.task);
    expect(xmas.occasion, plain.occasion);
    expect(xmas.danger, plain.danger);
  });

  test('THM-1 Classic has no palette or scene', () {
    final art = buildTheme(Brightness.dark).extension<ThemeArt>()!;
    expect(art.themed, isFalse);
    expect(art.sceneAsset, isNull);
    expect(art.costume, Costume.none);
  });

  test('THM-5 preview counts down 30 s, then ends and stays until cleared', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final n = c.read(previewProvider.notifier)..start(ThemeId.sakura);
    expect(c.read(previewProvider).secondsLeft, 30);
    for (var i = 0; i < 29; i++) {
      n.tick();
    }
    expect(c.read(previewProvider).running, isTrue);
    expect(c.read(previewProvider).secondsLeft, 1);
    n.tick();
    expect(c.read(previewProvider).ended, isTrue);
    expect(c.read(previewProvider).theme, ThemeId.sakura);
    n.clear();
    expect(c.read(previewProvider).theme, isNull);
  });

  testWidgets('THM-3 every bell costume paints in every mood', (tester) async {
    for (final costume in Costume.values) {
      for (final mood in BellMood.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: Bell(size: 120, mood: mood, costume: costume),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: '$costume $mood');
      }
    }
  });
}
