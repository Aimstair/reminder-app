/// Pro ownership, the theme in use and the 30-second theme preview (PRO-2, THM-1, THM-5, THM-7).
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/prefs_repository.dart';
import '../ui/themes.dart';
import 'providers.dart';

/// PRO-2: the local Pro flag (set by the purchase service, cleared when Play says it's gone).
final proProvider = Provider<bool>((ref) => ref.watch(prefsRepoProvider).flag(PrefKeys.proOwned));

/// PRO-8: purchase month (yyyy-MM), or null.
final proSinceProvider = Provider<DateTime?>((ref) {
  final s = ref.watch(prefsRepoProvider).string(PrefKeys.proSince);
  return s == null ? null : DateTime.tryParse('$s-01');
});

/// PRF-14 as chosen; a Pro theme only counts while Pro is owned (PRO-7).
final chosenThemeProvider = Provider<ThemeId>((ref) {
  final id = ThemeId.parse(ref.watch(prefsRepoProvider).string(PrefKeys.appTheme));
  return id.isPro && !ref.watch(proProvider) ? ThemeId.classic : id;
});

/// THM-5: a running preview (theme + seconds left). When the time runs out, [ended] is set and the
/// theme stays on screen under the "That was …" sheet until the sheet closes ([clear]).
@immutable
class PreviewState {
  const PreviewState({this.theme, this.secondsLeft = 0, this.ended = false});
  final ThemeId? theme;
  final int secondsLeft;
  final bool ended;

  bool get running => theme != null && !ended;
}

class PreviewNotifier extends Notifier<PreviewState> {
  static const length = 30; // seconds (THM-5)
  Timer? _timer;

  @override
  PreviewState build() {
    ref.onDispose(() => _timer?.cancel());
    return const PreviewState();
  }

  void start(ThemeId id) {
    _timer?.cancel();
    state = PreviewState(theme: id, secondsLeft: length);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  @visibleForTesting
  void tick() {
    if (!state.running) return;
    final left = state.secondsLeft - 1;
    if (left > 0) {
      state = PreviewState(theme: state.theme, secondsLeft: left);
    } else {
      _timer?.cancel();
      state = PreviewState(theme: state.theme, ended: true);
    }
  }

  /// ✕, leaving the app, or closing the end sheet: back to the theme in use, nothing saved.
  void clear() {
    _timer?.cancel();
    state = const PreviewState();
  }
}

final previewProvider = NotifierProvider<PreviewNotifier, PreviewState>(PreviewNotifier.new);

/// The theme on screen: a preview wins over the chosen theme (THM-5).
final activeThemeProvider = Provider<ThemeId>(
  (ref) => ref.watch(previewProvider).theme ?? ref.watch(chosenThemeProvider),
);

/// PRF-15 / THM-4: falling effects on (Reduce Motion is checked where they're drawn).
final fallingEffectsProvider = Provider<bool>(
  (ref) => ref.watch(prefsRepoProvider).flag(PrefKeys.fallingEffects, fallback: true),
);

/// THM-8 / PRF-16: the launcher icon. Classic, Ocean and Autumn icons are free; Pro icons need Pro
/// (PRO-7); a preview never changes it (THM-5).
final appIconProvider = Provider<ThemeId>((ref) {
  final repo = ref.watch(prefsRepoProvider);
  final id = repo.flag(PrefKeys.iconMatchesTheme, fallback: true)
      ? ref.watch(chosenThemeProvider)
      : ThemeId.parse(repo.string(PrefKeys.appIcon));
  return id.isPro && !ref.watch(proProvider) ? ThemeId.classic : id;
});
