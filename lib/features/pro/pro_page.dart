/// S-70 Pro (design T10): the fan of themes, what Pro includes, the early-bird card, and the Get Pro
/// button with Play's prices (PRO-5) and the real spots left (PRO-6). Pops `true` once bought.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/pro_providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/pro_store.dart';
import '../../ui/icons.dart';
import '../../ui/motion.dart';
import '../../ui/tokens.dart';
import 'pro_common.dart';

class ProPage extends ConsumerStatefulWidget {
  const ProPage({super.key});

  @override
  ConsumerState<ProPage> createState() => _ProPageState();
}

class _ProPageState extends ConsumerState<ProPage> {
  StreamSubscription<ProEvent>? _events;

  @override
  void initState() {
    super.initState();
    final store = ref.read(proStoreProvider.notifier);
    _events = store.events.listen(_onEvent);
    store.loadPrices();
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  void _onEvent(ProEvent e) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    switch (e) {
      case ProEvent.purchased:
        Navigator.of(context).pop(true); // → S-71 shown by the opener
      case ProEvent.restoreNone:
        _snack(l10n.proRestoreNone);
      case ProEvent.errorPlay:
        _snack(l10n.proErrorPlay);
      case ProEvent.unavailable:
        _snack(l10n.proErrorUnavailable);
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final owned = ref.watch(proProvider);
    final busy = ref.watch(proStoreProvider).busy;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [dark ? const Color(0xFF2A2215) : const Color(0xFFFFF4DE), c.bgGrouped],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.s, 0),
                child: Row(
                  children: [
                    Material(
                      color: c.textPrimary.withValues(alpha: 0.08),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                        icon: Icon(AppIcons.close, color: c.textSecondary, size: 20),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const Spacer(),
                    if (!owned)
                      TextButton(
                        onPressed: busy ? null : ref.read(proStoreProvider.notifier).restore,
                        child: Text(l10n.proRestore),
                      ),
                  ],
                ),
              ),
              // Sized to fit one screen on a typical phone: the fan takes what the compact cards leave
              // and shrinks first; very small screens (or large text) still scroll.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final fan = (box.maxHeight - 470).clamp(110.0, 250.0);
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
                      children: [
                        FadeSlideIn(
                          child: SizedBox(
                            height: fan,
                            child: Image.asset('assets/themes/pro-fan.png', excludeFromSemantics: true),
                          ),
                        ),
                        Text(l10n.proTitle, textAlign: TextAlign.center, style: text.headlineMedium),
                        Text(
                          l10n.proSub,
                          textAlign: TextAlign.center,
                          style: text.bodyLarge?.copyWith(color: c.textSecondary),
                        ),
                        const SizedBox(height: Space.m),
                        FadeSlideIn(index: 1, child: _Benefits()),
                        const SizedBox(height: Space.s),
                        FadeSlideIn(index: 2, child: _EarlyBird()),
                      ],
                    );
                  },
                ),
              ),
              if (owned)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.l),
                  child: const SupporterBadge(),
                )
              else ...[
                const Padding(padding: EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 0), child: _BuyButton()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.m),
                  child: Text(l10n.proFinePrint, style: text.bodySmall),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Benefits extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final rows = [
      (AppIcons.appearance, const Color(0xFFE08600), l10n.proBenThemes, l10n.proBenThemesSub),
      (AppIcons.deviceMobile, const Color(0xFF007AFF), l10n.proBenIcons, l10n.proBenIconsSub),
      (AppIcons.infinity, const Color(0xFF5856D6), l10n.proBenFuture, l10n.proBenFutureSub),
      (AppIcons.handHeart, const Color(0xFFFF2D55), l10n.proBenSupport, l10n.proBenSupportSub),
    ];
    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.card + 6)),
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Column(
        children: [
          for (final (i, (icon, color, title, sub)) in rows.indexed) ...[
            if (i > 0) Divider(indent: 64 + Space.l, height: 0.5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s + 2),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: Space.m + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Early-bird card with the rising-bars chart (T10): the first bar is today's step.
class _EarlyBird extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.card + 6)),
      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, h) in [12.0, 16.0, 20.0, 24.0, 28.0, 32.0, 36.0, 40.0].indexed)
                  Container(
                    width: 7,
                    height: h,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      color: i == 0 ? proGold : proGold.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.proEarlyTitle, style: text.titleMedium),
                Text(l10n.proEarlyBody, style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// PRO-5 / PRO-6 / PRO-3: "Get Pro · ~~$9.99~~ $2.99" and "7 of 25 spots left at this price".
class _BuyButton extends ConsumerWidget {
  const _BuyButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final s = ref.watch(proStoreProvider);
    final ladder = ref.watch(ladderProvider).value;
    final onAccent = onAccentOf(context);
    final line1 = text.titleLarge?.copyWith(color: onAccent);
    final spots = ladder != null && ladder.showSpots && s.price != null;
    return Semantics(
      button: true,
      child: Material(
        color: c.accent,
        borderRadius: BorderRadius.circular(Radii.card),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          onTap: s.pending || s.busy ? null : ref.read(proStoreProvider.notifier).buy,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s + 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (s.pending)
                    Text(l10n.proPending, style: line1)
                  else if (s.busy)
                    SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: onAccent))
                  else
                    Text.rich(
                      TextSpan(
                        style: line1,
                        children: [
                          TextSpan(text: l10n.proGetPro),
                          if (s.price != null) ...[
                            const TextSpan(text: ' · '),
                            if (s.crossedOut != null) ...[
                              TextSpan(
                                text: s.crossedOut,
                                style: TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: onAccent.withValues(alpha: 0.7),
                                  color: onAccent.withValues(alpha: 0.7),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const TextSpan(text: ' '),
                            ],
                            TextSpan(text: s.price),
                          ],
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  if (spots && !s.pending)
                    Text(
                      l10n.proSpotsLeft(ladder.spotsLeft, ladder.stepSize),
                      style: text.titleSmall?.copyWith(color: onAccent.withValues(alpha: 0.9)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// The accent's text color: white on Classic, the theme's onAccent on a Pro theme.
Color onAccentOf(BuildContext context) => Theme.of(context).floatingActionButtonTheme.foregroundColor ?? Colors.white;
