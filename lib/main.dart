import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'app/app_services.dart';
import 'app/pro_providers.dart';
import 'app/providers.dart';
import 'app/update_provider.dart';
import 'app/router.dart';
import 'data/prefs_repository.dart';
import 'features/actions/occurrence_actions.dart';
import 'features/capture/capture_sheet.dart';
import 'features/pro/preview.dart';
import 'integrations/crash_reporting.dart';
import 'l10n/gen/app_localizations.dart';
import 'native/platform_gateway.dart';
import 'services/pro_store.dart';
import 'services/reminder_service.dart';
import 'ui/format.dart';
import 'ui/theme.dart';

/// Bootstrap (architecture.md §2): services → providers → router.
Future<void> main() => runWithCrashReporting(() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Font licences (Inter OFL, Phosphor MIT) must ship with the app; they show on the licences page.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter'], await rootBundle.loadString('assets/fonts/Inter-OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Phosphor Icons'], await rootBundle.loadString('assets/fonts/Phosphor-MIT.txt'));
    yield LicenseEntryWithLineBreaks(['Cinzel'], await rootBundle.loadString('assets/fonts/Cinzel-OFL.txt'));
  });
  // S-19 maps in a TextureView: Flutter keeps them alive under other screens (a SurfaceView falls
  // back to virtual-display mode, which drops the map whenever a route covers it).
  MapLibreMap.useHybridComposition = true;
  final platform = PlatformGateway();
  final services = await AppServices.start(platform: platform);
  runApp(ProviderScope(overrides: [servicesProvider.overrideWithValue(services)], child: const ReminderApp()));
});

class ReminderApp extends ConsumerStatefulWidget {
  const ReminderApp({super.key});

  @override
  ConsumerState<ReminderApp> createState() => _ReminderAppState();
}

class _ReminderAppState extends ConsumerState<ReminderApp> {
  late final GoRouter _router = buildRouter(ref.read(servicesProvider).prefs);
  late final AppLifecycleListener _lifecycle;
  final _subs = <StreamSubscription<String>>[];

  @override
  void initState() {
    super.initState();
    // THM-5: leaving the app ends a theme preview.
    _lifecycle = AppLifecycleListener(onResume: _onResume, onHide: () => ref.read(previewProvider.notifier).clear());
    final s = ref.read(servicesProvider);
    final p = s.platform;
    if (p != null) {
      _subs
        ..add(p.launchActions.listen(_launch))
        ..add(p.sharedText.listen(_shared));
      // UPD-3: the flexible update finished downloading.
      p.updateDownloaded.listen((_) => ref.read(updateProvider.notifier).downloaded());
      // THM-8: keep the launcher icon in step with Pro, the theme and PRF-16.
      ref.listenManual(appIconProvider, (_, id) => p.setAppIcon(id.name).catchError((_) {}), fireImmediately: true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Apply notification taps and resync alarms (architecture.md §6); the first frame doesn't wait.
      await _refresh();
      // Cold start from the tile / widget / a notification / the share sheet.
      final action = await p?.takeLaunchAction();
      if (action != null) _launch(action);
      final text = await p?.takeSharedText();
      if (text != null) _shared(text);
      // PRO-2: ask Play what the user owns (real devices only).
      if (p != null) await ref.read(proStoreProvider.notifier).start();
    });
  }

  Future<void> _refresh() async {
    final s = ref.read(servicesProvider);
    await s.refresh();
    if (!mounted) return;
    ref
      ..invalidate(prefsProvider) // device zone may have changed (TIM-15)
      ..invalidate(nowProvider)
      ..invalidate(missedCountProvider);
    await ref.read(permissionsProvider.notifier).refresh();
    unawaited(ref.read(updateProvider.notifier).check()); // UPD-1
    await _travelPrompt();
  }

  Future<void> _onResume() => _refresh();

  BuildContext? get _ctx => rootNavigatorKey.currentContext;

  /// `capture` (QS tile S-62, widget [+] S-61) or `open:<alarmKey>` (notification body, NTF-3).
  void _launch(String action) {
    final ctx = _ctx;
    if (ctx == null || !ref.read(servicesProvider).prefs.onboarded) return;
    if (action == 'capture') {
      showCaptureSheet(ctx);
    } else if (action.startsWith('open:')) {
      final occ = parseAlarmKey(action.substring(5));
      if (occ != null) _router.push(detailPath(occ.reminderId, occ.occurrenceKey));
    }
  }

  /// S-63 share target (FL-5): pre-filled capture, preview before saving (CAP-7, CAP-12).
  void _shared(String text) {
    final ctx = _ctx;
    if (ctx == null || !ref.read(servicesProvider).prefs.onboarded) return;
    showCaptureSheet(ctx, text: text);
  }

  /// TIM-8: once per new zone, offer to switch the default zone (PRF-2).
  Future<void> _travelPrompt() async {
    final s = ref.read(servicesProvider);
    final p = s.prefs.current;
    final ctx = _ctx;
    if (ctx == null || !s.prefs.onboarded || !p.askOnTravel) return;
    final here = p.deviceTimeZone;
    if (here == p.defaultTimeZone || here == 'UTC' || s.prefs.string('travel_asked') == here) return;
    await s.prefs.set('travel_asked', here);
    if (!ctx.mounted) return;
    final l10n = AppLocalizations.of(ctx);
    final switchIt = await showDialog<bool>(
      context: ctx,
      builder: (dctx) => AlertDialog(
        title: Text(l10n.travelTitle(Fmt.city(here))),
        content: Text(l10n.travelBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx, false),
            child: Text(l10n.actionKeepCity(Fmt.city(p.defaultTimeZone))),
          ),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text(l10n.actionSwitch)),
        ],
      ),
    );
    if (switchIt == true) {
      await s.prefs.set(PrefKeys.defaultTimeZone, here);
      await s.service.resync();
    }
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(prefsRepoProvider).string(PrefKeys.theme) ?? 'system';
    final look = ref.watch(activeThemeProvider); // THM-1, THM-5
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      theme: buildTheme(Brightness.light, look),
      darkTheme: buildTheme(Brightness.dark, look),
      themeMode: switch (theme) {
        _ when look.darkOnly => ThemeMode.dark, // THM-2
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
      // THM-7: themes cross-fade, at once with Reduce Motion.
      themeAnimationDuration: WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 350),
      // S-72: the preview bar floats over every screen.
      builder: (context, child) =>
          PreviewOverlay(navigatorContext: () => rootNavigatorKey.currentContext, child: child ?? const SizedBox()),
    );
  }
}
