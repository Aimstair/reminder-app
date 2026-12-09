/// Shared bits of the Pro & themes screens (S-59, S-70–S-73): theme names, the PRO chip, the
/// supporter badge, and choosing a theme (THM-7).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/pro_providers.dart';
import '../../app/providers.dart';
import '../../data/prefs_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/icons.dart';
import '../../ui/themes.dart';
import '../../ui/tokens.dart';
import 'thanks_sheet.dart';

String themeName(AppLocalizations l10n, ThemeId id) => switch (id) {
  ThemeId.classic => l10n.themeClassic,
  ThemeId.ocean => l10n.themeOcean,
  ThemeId.autumn => l10n.themeAutumn,
  ThemeId.christmas => l10n.themeChristmas,
  ThemeId.sakura => l10n.themeSakura,
  ThemeId.medieval => l10n.themeMedieval,
  ThemeId.nightSky => l10n.themeNightSky,
};

/// Gold "Pro" accent from the designs (chips, badge, early-bird bars).
const proGold = Color(0xFFFF9500);

/// S-70 opens as a full-screen page (PRO-9: only from Themes, a Pro chip, the preview, Settings).
/// After a purchase the thank-you sheet (S-71) shows here; [apply] is the theme the user was
/// reaching for, which then becomes the theme in use.
Future<void> openPro(BuildContext context, {WidgetRef? ref, ThemeId? apply, bool onThemes = false}) async {
  final bought = await context.push<bool>('/pro');
  if (bought != true || !context.mounted) return;
  if (apply != null && ref != null) await ref.read(servicesProvider).prefs.set(PrefKeys.appTheme, apply.name);
  if (context.mounted) await showThanks(context, onThemes: onThemes);
}

/// THM-7: Pro (or Classic) applies at once; a Pro theme without Pro opens the Pro screen.
void chooseTheme(BuildContext context, WidgetRef ref, ThemeId id, {bool onThemes = false}) {
  if (id.isPro && !ref.read(proProvider)) {
    openPro(context, ref: ref, apply: id, onThemes: onThemes);
    return;
  }
  ref.read(servicesProvider).prefs.set(PrefKeys.appTheme, id.name);
}

/// Orange "PRO" chip on theme cards (T08).
class ProChip extends StatelessWidget {
  const ProChip({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFFFB340), proGold]),
      borderRadius: BorderRadius.circular(Radii.chip - 2),
    ),
    child: Text(
      label ?? AppLocalizations.of(context).themesProChip,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: const Color(0xFF8A4B00), fontWeight: FontWeight.w700, letterSpacing: 0.6),
    ),
  );
}

/// PRO-8: "Supporter since December 2026" with a crown (T11).
class SupporterBadge extends ConsumerWidget {
  const SupporterBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final since = ref.watch(proSinceProvider) ?? DateTime.now();
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
      decoration: BoxDecoration(color: const Color(0x26FF9500), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.crownSolid, size: 16, color: Color(0xFFB86E00)),
          const SizedBox(width: Space.s),
          Flexible(
            child: Text(
              AppLocalizations.of(context).proSupporterSince(Fmt.of(context).monthYear(since)),
              style: text.titleSmall?.copyWith(color: const Color(0xFFB86E00)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dashed outline for the "more coming" placeholders (T08, T18).
class DashedOutline extends StatelessWidget {
  const DashedOutline({super.key, required this.child, this.radius = Radii.card, this.circle = false});
  final Widget child;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashPainter(AppColors.of(context).textSecondary.withValues(alpha: 0.45), radius, circle),
    child: child,
  );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.radius, this.circle);
  final Color color;
  final double radius;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final path = circle
        ? (Path()..addOval(r.deflate(0.75)))
        : (Path()..addRRect(RRect.fromRectAndRadius(r.deflate(0.75), Radius.circular(radius))));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
