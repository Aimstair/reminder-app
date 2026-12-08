/// S-71 thank-you sheet (design T11): confetti and a happy bell, the supporter badge (PRO-8), and
/// Choose a theme → Themes (FL-20 step 5). Also shown when Restore finds the purchase (PRO-4).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../ui/bell.dart';
import '../../ui/tokens.dart';
import '../../ui/widgets.dart';
import 'pro_common.dart';

Future<void> showThanks(BuildContext context, {bool onThemes = false}) async {
  final choose = await showAppSheet<bool>(context, (ctx) => const _ThanksSheet());
  if (choose == true && !onThemes && context.mounted) context.push('/settings/themes');
}

class _ThanksSheet extends StatelessWidget {
  const _ThanksSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Bell(size: 150, mood: BellMood.party),
          const SizedBox(height: Space.s),
          Text(l10n.proThanksTitle, textAlign: TextAlign.center, style: text.headlineLarge),
          const SizedBox(height: Space.s),
          Text(
            l10n.proThanksBody,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: text.bodyMedium?.color),
          ),
          const SizedBox(height: Space.l),
          const SupporterBadge(),
          const SizedBox(height: Space.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.proChooseTheme)),
          ),
        ],
      ),
    );
  }
}
