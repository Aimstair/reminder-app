/// S-73 App icon (design T18; THM-8, PRF-16): one icon per theme (Classic, Ocean, Autumn free), Match my theme,
/// and a home-screen preview. Pushed from Settings → Views & appearance.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/pro_providers.dart';
import '../../app/providers.dart';
import '../../data/prefs_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/icons.dart';
import '../../ui/motion.dart';
import '../../ui/themes.dart';
import '../../ui/tokens.dart';
import '../../ui/widgets.dart';
import 'pro_common.dart';

class AppIconPage extends ConsumerWidget {
  const AppIconPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final current = ref.watch(appIconProvider);
    final repo = ref.watch(prefsRepoProvider);
    final pro = ref.watch(proProvider);
    final match = repo.flag(PrefKeys.iconMatchesTheme, fallback: true);
    final prefs = ref.read(servicesProvider).prefs;

    Future<void> pick(ThemeId id) async {
      if (id.isPro && !pro) return openPro(context);
      // Picking an icon by hand turns Match my theme off (PRF-16).
      await prefs.set(PrefKeys.iconMatchesTheme, false);
      await prefs.set(PrefKeys.appIcon, id.name);
    }

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xxxl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.appIconTitle, style: text.displaySmall),
                const SizedBox(height: Space.xs),
                Text(l10n.appIconSub, style: text.bodyLarge?.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          FadeSlideIn(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: Space.l, horizontal: Space.s),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.card + 6)),
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.82,
                children: [
                  for (final id in ThemeId.values)
                    _IconChoice(
                      id: id,
                      selected: id == current,
                      tag: id.isPro ? l10n.appIconPro : l10n.themesFree,
                      onTap: () => pick(id),
                    ),
                  Column(
                    children: [
                      SizedBox.square(
                        dimension: 76,
                        child: DashedOutline(
                          circle: true,
                          child: Center(child: Icon(AppIcons.add, color: c.textSecondary, size: 26)),
                        ),
                      ),
                      const SizedBox(height: Space.s),
                      Text(l10n.appIconMoreSoon, style: text.bodyLarge),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.l),
          InsetGroup(
            children: [
              SwitchRow(
                label: l10n.appIconMatch,
                value: match,
                onChanged: (v) => prefs.set(PrefKeys.iconMatchesTheme, v),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xl),
            child: Text(l10n.appIconMatchNote, style: text.bodySmall),
          ),
          _HomePreview(icon: current),
        ],
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({required this.id, required this.selected, required this.tag, required this.onTap});
  final ThemeId id;
  final bool selected;
  final String tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final name = themeName(AppLocalizations.of(context), id);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            AnimatedContainer(
              duration: Motion.micro,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? c.accent : Colors.transparent, width: 2.5),
              ),
              child: ClipOval(child: Image.asset('assets/themes/icon-${id.name}.png', width: 70, height: 70)),
            ),
            const SizedBox(height: Space.xs),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyLarge),
            Text(tag, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// A home-screen row with the chosen icon among a few system apps (T18).
class _HomePreview extends StatelessWidget {
  const _HomePreview({required this.icon});
  final ThemeId icon;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: Colors.white,
      shadows: const [Shadow(blurRadius: 4, color: Colors.black38)],
    );
    Widget app(Widget glyph, String name) => Column(
      children: [
        SizedBox.square(dimension: 58, child: glyph),
        const SizedBox(height: Space.s),
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: label),
      ],
    );
    Widget round(Color color, IconData i) => DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(i, color: Colors.white, size: 28),
    );
    return ExcludeSemantics(
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card + 6),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1F3F66), Color(0xFF3B6E8F), Color(0xFFD18D6E)],
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            app(round(const Color(0xFF34C759), AppIcons.call), l10n.appIconDemoPhone),
            app(ClipOval(child: Image.asset('assets/themes/icon-${icon.name}.png')), l10n.appName),
            app(round(const Color(0xFF0A84FF), AppIcons.chatCircle), l10n.appIconDemoMessages),
            app(round(const Color(0xFF3A3A3C), AppIcons.camera), l10n.appIconDemoCamera),
          ],
        ),
      ),
    );
  }
}
