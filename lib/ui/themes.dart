/// Pro themes (THM-1–8, DS18): palettes, header art, bell costumes and particles per theme.
/// Designs: docs/design/themes/ (T01–T18); colors copied from docs/design/mockups/src/themes.html.
library;

import 'package:flutter/material.dart';

/// THM-1: Classic is free; the others need Pro.
enum ThemeId {
  classic,
  christmas,
  sakura,
  medieval,
  nightSky;

  bool get isPro => this != classic;

  /// THM-2: Night Sky ignores the Light setting.
  bool get darkOnly => this == nightSky;

  static ThemeId parse(String? s) => values.firstWhere((t) => t.name == s, orElse: () => classic);
}

enum Particle { none, snow, petals, stars }

enum Costume { none, santa, sakura, knight, nightcap }

/// One theme in one brightness. Classic has no palette (the app's normal tokens apply).
@immutable
class ThemePalette {
  const ThemePalette({
    required this.bg,
    required this.surface,
    required this.text,
    required this.text2,
    required this.separator,
    required this.accent,
    required this.onAccent,
    required this.headerText,
    required this.headerDate,
    required this.pill,
    required this.sectionText,
    required this.ring,
    this.cardEdge,
  });

  final Color bg, surface, text, text2, separator, accent, onAccent;

  /// Text over the header scene: greeting and icons, the date line, the view pill's fill.
  final Color headerText, headerDate, pill;

  /// Section headings ("Today") and the progress ring.
  final Color sectionText, ring;

  /// Medieval only: a faint brown edge on cards instead of a frame.
  final Color? cardEdge;
}

/// Read with `ThemeArt.of(context)`; always present (Classic when no Pro theme is active).
@immutable
class ThemeArt extends ThemeExtension<ThemeArt> {
  const ThemeArt({required this.id, required this.dark, this.palette});

  final ThemeId id;
  final bool dark;
  final ThemePalette? palette;

  static const classicLight = ThemeArt(id: ThemeId.classic, dark: false);

  static ThemeArt of(BuildContext context) => Theme.of(context).extension<ThemeArt>() ?? classicLight;

  bool get themed => id != ThemeId.classic;

  Costume get costume => costumeOf(id);

  Particle get particle => switch (id) {
    ThemeId.christmas => Particle.snow,
    ThemeId.sakura => Particle.petals,
    ThemeId.nightSky => Particle.stars,
    _ => Particle.none,
  };

  /// Header scene with its themed edge, 390 × 250 pt, rendered from the approved designs
  /// (tool/themes/render_scenes.sh).
  String? get sceneAsset => themed ? 'assets/themes/${id.name}-${dark ? 'dark' : 'light'}.png' : null;

  /// Medieval headings use Cinzel (SIL OFL).
  String? get headingFamily => id == ThemeId.medieval ? 'Cinzel' : null;

  static Costume costumeOf(ThemeId id) => switch (id) {
    ThemeId.christmas => Costume.santa,
    ThemeId.sakura => Costume.sakura,
    ThemeId.medieval => Costume.knight,
    ThemeId.nightSky => Costume.nightcap,
    ThemeId.classic => Costume.none,
  };

  @override
  ThemeArt copyWith() => this;

  @override
  ThemeArt lerp(ThemeArt? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// The palette of [id] in [brightness]; null for Classic.
ThemePalette? paletteOf(ThemeId id, Brightness brightness) {
  final dark = brightness == Brightness.dark || id.darkOnly;
  return switch (id) {
    ThemeId.classic => null,
    ThemeId.christmas => dark ? _christmasDark : _christmasLight,
    ThemeId.sakura => dark ? _sakuraDark : _sakuraLight,
    ThemeId.medieval => dark ? _medievalDark : _medievalLight,
    ThemeId.nightSky => _night,
  };
}

const _christmasLight = ThemePalette(
  bg: Color(0xFFFBF7F1),
  surface: Color(0xFFFFFFFF),
  text: Color(0xFF1B1B1B),
  text2: Color(0x8C282828),
  separator: Color(0x17000000),
  accent: Color(0xFFC8102E),
  onAccent: Color(0xFFFFFFFF),
  headerText: Color(0xFF16301F),
  headerDate: Color(0xFFC8102E),
  pill: Color(0xB3FFFFFF),
  sectionText: Color(0xFF1E5A3A),
  ring: Color(0xFF1E7A4A),
);

const _christmasDark = ThemePalette(
  bg: Color(0xFF0B1712),
  surface: Color(0xFF14241C),
  text: Color(0xFFF4F1EA),
  text2: Color(0x8CF4F1EA),
  separator: Color(0x14FFFFFF),
  accent: Color(0xFFE5484D),
  onAccent: Color(0xFFFFFFFF),
  headerText: Color(0xFFFFFFFF),
  headerDate: Color(0xFFFFCF5C),
  pill: Color(0x1FFFFFFF),
  sectionText: Color(0xFFFFCF5C),
  ring: Color(0xFF3DD68C),
);

const _sakuraLight = ThemePalette(
  bg: Color(0xFFFFF6F8),
  surface: Color(0xFFFFFFFF),
  text: Color(0xFF2A1A20),
  text2: Color(0x8C3C1E28),
  separator: Color(0x175A1E32),
  accent: Color(0xFFE0457B),
  onAccent: Color(0xFFFFFFFF),
  headerText: Color(0xFF3A1E2A),
  headerDate: Color(0xFFE0457B),
  pill: Color(0xB3FFFFFF),
  sectionText: Color(0xFF3A1E2A),
  ring: Color(0xFFE0457B),
);

const _sakuraDark = ThemePalette(
  bg: Color(0xFF160F14),
  surface: Color(0xFF22171E),
  text: Color(0xFFFBEFF3),
  text2: Color(0x8CFBEFF3),
  separator: Color(0x14FFFFFF),
  accent: Color(0xFFFF7AA8),
  onAccent: Color(0xFF2A0F1A),
  headerText: Color(0xFFFFFFFF),
  headerDate: Color(0xFFFFB3CB),
  pill: Color(0x1FFFFFFF),
  sectionText: Color(0xFFFFB3CB),
  ring: Color(0xFFFF7AA8),
);

const _medievalLight = ThemePalette(
  bg: Color(0xFFF1E6CC),
  surface: Color(0xFFFBF4E3),
  text: Color(0xFF2B1D0E),
  text2: Color(0x992B1D0E),
  separator: Color(0x336E5028),
  accent: Color(0xFF8B1E1E),
  onAccent: Color(0xFFF8E9C8),
  headerText: Color(0xFF2B1D0E),
  headerDate: Color(0xFF8B1E1E),
  pill: Color(0xBFFBF4E3),
  sectionText: Color(0xFF6E1717),
  ring: Color(0xFF8B1E1E),
  cardEdge: Color(0x298C6937),
);

const _medievalDark = ThemePalette(
  bg: Color(0xFF17100A),
  surface: Color(0xFF241910),
  text: Color(0xFFF1E4C8),
  text2: Color(0x8CF1E4C8),
  separator: Color(0x26D9A441),
  accent: Color(0xFFD9A441),
  onAccent: Color(0xFF2A1B08),
  headerText: Color(0xFFF6E7C6),
  headerDate: Color(0xFFD9A441),
  pill: Color(0xB3241910),
  sectionText: Color(0xFFD9A441),
  ring: Color(0xFFD9A441),
  cardEdge: Color(0x1AD9A441),
);

const _night = ThemePalette(
  bg: Color(0xFF070A17),
  surface: Color(0xFF11162C),
  text: Color(0xFFEEF0FF),
  text2: Color(0x8CEEF0FF),
  separator: Color(0x1AA0AAFF),
  accent: Color(0xFF8C9EFF),
  onAccent: Color(0xFF0B1033),
  headerText: Color(0xFFFFFFFF),
  headerDate: Color(0xFFFFD27A),
  pill: Color(0x1AFFFFFF),
  sectionText: Color(0xFFC9D1FF),
  ring: Color(0xFFFFD27A),
);

/// THM-6: the theme of the season by the phone's date.
ThemeId seasonTheme(DateTime d) {
  final md = d.month * 100 + d.day;
  if (md >= 1201 || md <= 106) return ThemeId.christmas;
  if (md >= 315 && md <= 430) return ThemeId.sakura;
  if (md >= 615 && md <= 831) return ThemeId.nightSky;
  return ThemeId.medieval;
}
