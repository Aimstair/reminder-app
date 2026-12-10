/// In-app updates through Google Play, flexible style (UPD-1–3).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/prefs_repository.dart';
import 'providers.dart';

/// What the home banner shows (UPD-2, UPD-3).
sealed class UpdateBanner {
  const UpdateBanner();
}

/// G11: a newer version ([versionCode]) can be downloaded.
class UpdateAvailable extends UpdateBanner {
  const UpdateAvailable(this.versionCode);
  final int versionCode;

  @override
  bool operator ==(Object other) => other is UpdateAvailable && other.versionCode == versionCode;

  @override
  int get hashCode => versionCode.hashCode;
}

/// G12: downloaded, waiting for Restart.
class UpdateReady extends UpdateBanner {
  const UpdateReady();

  @override
  bool operator ==(Object other) => other is UpdateReady;

  @override
  int get hashCode => 0;
}

/// Reads Play's answer (`none`, `available:<code>`, `downloaded`). A version the user closed with ✕
/// stays hidden (UPD-2); a downloaded update always shows (UPD-3). Anything unexpected → nothing.
UpdateBanner? updateBannerFor(String status, Set<String> dismissed) {
  if (status == 'downloaded') return const UpdateReady();
  if (!status.startsWith('available:')) return null;
  final code = int.tryParse(status.substring('available:'.length));
  if (code == null || dismissed.contains('$code')) return null;
  return UpdateAvailable(code);
}

class UpdateNotifier extends Notifier<UpdateBanner?> {
  @override
  UpdateBanner? build() => null;

  /// UPD-1: on open and on return, after onboarding; Play installs only.
  Future<void> check() async {
    final s = ref.read(servicesProvider);
    final p = s.platform;
    if (p == null || !s.prefs.onboarded) return;
    try {
      state = updateBannerFor(await p.checkUpdate(), s.prefs.stringSet(PrefKeys.updateDismissed));
    } catch (_) {
      // Not from Play, offline, or Play unavailable: show nothing.
    }
  }

  /// UPD-2 Update: Play shows its own confirmation, then downloads in the background.
  Future<void> start() async {
    final p = ref.read(servicesProvider).platform;
    if (p == null) return;
    try {
      await p.startUpdate();
    } catch (_) {}
  }

  /// UPD-2 ✕: hide this version only.
  Future<void> dismiss() async {
    final b = state;
    if (b is! UpdateAvailable) return;
    state = null;
    final prefs = ref.read(servicesProvider).prefs;
    await prefs.set(PrefKeys.updateDismissed, [...prefs.stringSet(PrefKeys.updateDismissed), '${b.versionCode}']);
  }

  /// UPD-3: pushed by Kotlin when the download finishes.
  void downloaded() => state = const UpdateReady();

  /// UPD-3 Restart.
  Future<void> restart() async {
    try {
      await ref.read(servicesProvider).platform?.completeUpdate();
    } catch (_) {}
  }
}

final updateProvider = NotifierProvider<UpdateNotifier, UpdateBanner?>(UpdateNotifier.new);
