/// S-59 Themes (design T08): theme of the season (THM-6), every theme as a card (THM-1, THM-7), the
/// falling-effects switch (PRF-15). Pushed from Settings → Themes and the ways in of THM-9; once after
/// onboarding as *Make it yours* with Done (PRO-9, design T35).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/pro_providers.dart';
import '../../app/providers.dart';
import '../../data/prefs_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/bell.dart';
import '../../ui/icons.dart';
import '../../ui/motion.dart';
import '../../ui/themes.dart';
import '../../ui/tokens.dart';
import '../../ui/widgets.dart';
import 'pro_common.dart';

class ThemesPage extends ConsumerWidget {
  const ThemesPage({super.key, this.firstRun = false, this.captureAfter = false});

  /// PRO-9: shown once after onboarding — header, no note or switch, Done pinned at the bottom.
  final bool firstRun;

  /// FL-1 step 7: Home opens the capture sheet when no reminder was saved during onboarding.
  final bool captureAfter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final chosen = ref.watch(chosenThemeProvider);
    void done() => context.go(captureAfter ? '/?capture=1' : '/');
    final list = ListView(
      padding: EdgeInsets.fromLTRB(Space.l, firstRun ? Space.xl : Space.s, Space.l, firstRun ? Space.l : Space.xxxl),
      children: [
        if (firstRun)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xs, 0, Space.xs, Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.themesFirstTitle, style: text.displaySmall),
                const SizedBox(height: Space.xs),
                Text(l10n.themesFirstSub, style: text.bodyMedium),
              ],
            ),
          ),
        FadeSlideIn(child: _SeasonCard(season: seasonTheme(DateTime.now()))),
        GroupCaption(l10n.themesAll, inset: Space.l),
        FadeSlideIn(
          index: 1,
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: Space.m,
            crossAxisSpacing: Space.m,
            childAspectRatio: 174 / 138,
            children: [
              for (final id in ThemeId.values)
                _ThemeCard(id: id, selected: id == chosen, onTap: () => chooseTheme(context, ref, id, onThemes: true)),
              DashedOutline(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.m),
                    child: Text(
                      l10n.themesMore,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!firstRun) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.xl),
            child: Text(l10n.themesNote, style: text.bodySmall),
          ),
          FadeSlideIn(
            index: 2,
            child: InsetGroup(
              indent: 56,
              children: [
                SwitchRow(
                  icon: AppIcons.sparkle,
                  color: c.accent,
                  label: l10n.fallingEffects,
                  subtitle: l10n.fallingEffectsDesc,
                  value: ref.watch(fallingEffectsProvider),
                  onChanged: (v) => ref.read(servicesProvider).prefs.set(PrefKeys.fallingEffects, v),
                ),
              ],
            ),
          ),
        ],
      ],
    );
    if (!firstRun) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.themesTitle)),
        body: list,
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) done();
      },
      child: Scaffold(
        body: SafeArea(bottom: false, child: list),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.m),
            child: SizedBox(
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card + 4)),
                  textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                onPressed: done,
                child: Text(l10n.themesFirstDone),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// THM-6: the season's scene, its costumed bell, and Preview (not Pro) or Use it / In use (Pro).
class _SeasonCard extends ConsumerWidget {
  const _SeasonCard({required this.season});
  final ThemeId season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final pro = ref.watch(proProvider);
    final inUse = ref.watch(chosenThemeProvider) == season;
    final accent = paletteOf(season, Brightness.light)!.accent;
    final label = !pro ? l10n.themesPreview : (inUse ? l10n.themesInUse : l10n.themesUseIt);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.card + 6),
      child: SizedBox(
        height: 156,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/themes/spot-${season.name}.png', fit: BoxFit.cover, excludeFromSemantics: true),
            Positioned(
              right: Space.m,
              top: Space.m,
              child: Bell(size: 72, costume: ThemeArt.costumeOf(season)),
            ),
            Positioned(
              left: Space.l,
              right: 110,
              bottom: Space.l,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.themesSeasonKicker,
                    style: text.labelMedium?.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    l10n.themesSeasonTitle(themeName(l10n, season)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.headlineMedium?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: Space.s),
                  Material(
                    color: Colors.white,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: inUse && pro
                          ? null
                          : () {
                              if (pro) return chooseTheme(context, ref, season, onThemes: true);
                              ref.read(previewProvider.notifier).start(season); // THM-5
                              context.go('/');
                            },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(pro ? AppIcons.check : AppIcons.sparkle, size: 18, color: accent),
                            const SizedBox(width: Space.s),
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall?.copyWith(color: accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.id, required this.selected, required this.onTap});
  final ThemeId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    const r = BorderRadius.all(Radius.circular(Radii.card));
    return Semantics(
      button: true,
      selected: selected,
      label: themeName(l10n, id),
      child: AnimatedContainer(
        duration: Motion.micro,
        decoration: BoxDecoration(
          borderRadius: r,
          border: Border.all(color: selected ? c.accent : Colors.transparent, width: 3),
        ),
        child: Material(
          color: c.surface,
          borderRadius: r,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset('assets/themes/thumb-${id.name}.png', fit: BoxFit.cover, excludeFromSemantics: true),
                      Positioned(
                        left: Space.s,
                        bottom: 2,
                        child: Bell(size: 52, costume: ThemeArt.costumeOf(id)),
                      ),
                      if (selected)
                        Positioned(
                          right: Space.s,
                          top: Space.s,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: c.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(AppIcons.check, size: 14, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.s, Space.s),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          themeName(l10n, id),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium,
                        ),
                      ),
                      if (id.isPro) const ProChip() else Text(l10n.themesFree, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
