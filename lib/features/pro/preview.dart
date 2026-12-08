/// S-72 theme preview (designs T12, T13; THM-5): a floating bar over the whole app with the
/// countdown, Get Pro and ✕; when the time runs out, the "That was {theme}" sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/pro_providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/pro_store.dart';
import '../../ui/bell.dart';
import '../../ui/icons.dart';
import '../../ui/motion.dart';
import '../../ui/themes.dart';
import '../../ui/tokens.dart';
import '../../ui/widgets.dart';
import 'pro_common.dart';

/// Wraps the app (MaterialApp.builder). [navigatorContext] is a context under the router's
/// navigator, for opening the Pro screen and the end sheet.
class PreviewOverlay extends ConsumerStatefulWidget {
  const PreviewOverlay({super.key, required this.child, required this.navigatorContext});
  final Widget child;
  final BuildContext? Function() navigatorContext;

  @override
  ConsumerState<PreviewOverlay> createState() => _PreviewOverlayState();
}

class _PreviewOverlayState extends ConsumerState<PreviewOverlay> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(previewProvider, (prev, next) {
      if (next.ended && !(prev?.ended ?? false)) _showEnd(next.theme!);
    });
  }

  /// Get Pro from the bar or the sheet: the preview ends, Pro opens, and a purchase keeps the theme.
  Future<void> _getPro(ThemeId theme) async {
    ref.read(previewProvider.notifier).clear();
    final ctx = widget.navigatorContext();
    if (ctx != null && ctx.mounted) await openPro(ctx, ref: ref, apply: theme);
  }

  Future<void> _showEnd(ThemeId theme) async {
    final ctx = widget.navigatorContext();
    if (ctx == null) return ref.read(previewProvider.notifier).clear();
    ref.read(proStoreProvider.notifier).loadPrices();
    final buy = await showAppSheet<bool>(ctx, (_) => _EndSheet(theme: theme));
    if (buy == true) return _getPro(theme);
    ref.read(previewProvider.notifier).clear(); // back to the theme in use
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(previewProvider);
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: Space.m,
          right: Space.m,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.m),
              child: AnimatedSwitcher(
                duration: reduceMotion(context) ? Duration.zero : Motion.standard,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: p.running
                    ? _Bar(
                        key: ValueKey(p.theme),
                        state: p,
                        onGetPro: () => _getPro(p.theme!),
                        onClose: ref.read(previewProvider.notifier).clear,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({super.key, required this.state, required this.onGetPro, required this.onClose});
  final PreviewState state;
  final VoidCallback onGetPro, onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final accent = AppColors.of(context).accent;
    final name = themeName(l10n, state.theme!);
    return Material(
      color: const Color(0xF2303033),
      shape: const StadiumBorder(),
      elevation: 8,
      shadowColor: Colors.black45,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.s + 2, Space.s, Space.xs, Space.s),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: state.secondsLeft / PreviewNotifier.length,
                    strokeWidth: 4,
                    color: accent,
                    backgroundColor: Colors.white24,
                  ),
                  Text('${state.secondsLeft}', style: text.titleMedium?.copyWith(color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.previewTitle(name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(color: Colors.white),
                  ),
                  Text(
                    l10n.previewBackIn(state.secondsLeft),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                shape: const StadiumBorder(),
                minimumSize: const Size(64, 40),
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
              ),
              onPressed: onGetPro,
              child: Text(l10n.proGetPro),
            ),
            // No tooltip: the bar sits above the navigator's Overlay (MaterialApp.builder).
            Semantics(
              button: true,
              label: MaterialLocalizations.of(context).closeButtonTooltip,
              excludeSemantics: true,
              child: IconButton(
                onPressed: onClose,
                icon: const Icon(AppIcons.close, color: Colors.white70, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EndSheet extends ConsumerWidget {
  const _EndSheet({required this.theme});
  final ThemeId theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final price = ref.watch(proStoreProvider).price;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.s, Space.xl, Space.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Bell(size: 130, costume: ThemeArt.costumeOf(theme), mood: BellMood.happy),
          const SizedBox(height: Space.m),
          Text(l10n.previewEndedTitle(themeName(l10n, theme)), textAlign: TextAlign.center, style: text.headlineLarge),
          const SizedBox(height: Space.s),
          Text(
            l10n.previewEndedBody,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: text.bodyMedium?.color),
          ),
          const SizedBox(height: Space.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(price == null ? l10n.proGetPro : '${l10n.proGetPro} · $price'),
            ),
          ),
          const SizedBox(height: Space.s),
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.previewBackToClassic)),
        ],
      ),
    );
  }
}
