/// Routes (screens.md §2). First launch goes to onboarding (FL-1).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/prefs_repository.dart';
import '../features/completed/completed_page.dart';
import '../features/detail/detail_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/places/places_page.dart';
import '../features/pro/app_icon_page.dart';
import '../features/pro/pro_page.dart';
import '../features/pro/themes_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/settings_pages.dart';
import '../spike/alarm_spike_page.dart';
import '../ui/motion.dart';
import '../ui/tokens.dart';
import 'home_shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// `/item/<reminderId>/<yyyyMMddHHmm>` → occurrence key.
DateTime? parseOccurrenceSegment(String s) {
  if (s.length != 12 || int.tryParse(s) == null) return null;
  return DateTime.utc(
    int.parse(s.substring(0, 4)),
    int.parse(s.substring(4, 6)),
    int.parse(s.substring(6, 8)),
    int.parse(s.substring(8, 10)),
    int.parse(s.substring(10, 12)),
  );
}

/// Opening a reminder or Places: the page rises in with a fade and a small zoom, and settles back
/// out the same way. Fade only under Reduce Motion.
Page<void> zoomPage(GoRouterState state, Widget child) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: Motion.emphasized,
  reverseTransitionDuration: Motion.standard,
  transitionsBuilder: (context, animation, _, child) {
    final a = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final fade = FadeTransition(opacity: a, child: child);
    if (reduceMotion(context)) return fade;
    return SlideTransition(
      position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a),
      child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(a), child: fade),
    );
  },
);

GoRouter buildRouter(PrefsRepository prefs) => GoRouter(
  navigatorKey: rootNavigatorKey,
  redirect: (context, state) {
    final onboarding = state.matchedLocation == '/onboarding';
    if (!prefs.onboarded && !onboarding) return '/onboarding';
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (_, state) => HomeShell(openCapture: state.uri.queryParameters['capture'] == '1'),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (_, state) => OnboardingPage(replay: state.uri.queryParameters['replay'] == '1'),
    ),
    GoRoute(
      path: '/item/:id/:key',
      pageBuilder: (_, state) => zoomPage(
        state,
        DetailPage(
          reminderId: Uri.decodeComponent(state.pathParameters['id']!),
          occurrenceKey: parseOccurrenceSegment(state.pathParameters['key']!) ?? DateTime.utc(1970),
        ),
      ),
    ),
    // S-59 from the top-bar paintbrush, a view's bell and All clear (THM-9); ?first=1 once after
    // onboarding (PRO-9), then Home (with the capture sheet when ?capture=1).
    GoRoute(
      path: '/themes',
      builder: (_, state) => ThemesPage(
        firstRun: state.uri.queryParameters['first'] == '1',
        captureAfter: state.uri.queryParameters['capture'] == '1',
      ),
    ),
    GoRoute(path: '/search', builder: (_, _) => const SearchPage()),
    GoRoute(path: '/completed', builder: (_, _) => const CompletedPage()),
    GoRoute(path: '/places', pageBuilder: (_, state) => zoomPage(state, const PlacesPage())), // S-19
    GoRoute(
      path: '/settings',
      builder: (_, _) => const SettingsPage(),
      routes: [
        GoRoute(path: 'schedule', builder: (_, _) => const ScheduleSettingsPage()),
        GoRoute(path: 'timezone', builder: (_, _) => const TimeZoneSettingsPage()),
        GoRoute(path: 'alerts', builder: (_, _) => const AlertDefaultsPage()),
        GoRoute(path: 'notifications', builder: (_, _) => const NotificationSettingsPage()),
        GoRoute(path: 'calendars', builder: (_, _) => const CalendarSettingsPage()),
        GoRoute(path: 'views', builder: (_, _) => const ViewSettingsPage()),
        GoRoute(path: 'reliability', builder: (_, _) => const ReliabilityPage()),
        GoRoute(path: 'about', builder: (_, _) => const AboutPage()),
        GoRoute(path: 'themes', builder: (_, _) => const ThemesPage()), // S-59
        GoRoute(path: 'app-icon', builder: (_, _) => const AppIconPage()), // S-73
      ],
    ),
    // S-70 Pro: a full-screen page that slides up (PRO-9).
    GoRoute(
      path: '/pro',
      pageBuilder: (_, state) => MaterialPage<bool>(key: state.pageKey, fullscreenDialog: true, child: const ProPage()),
    ),
    // Alarm reliability tools from the v0 spike (fire log, permissions) — kept for device testing.
    GoRoute(path: '/diagnostics', builder: (_, _) => const AlarmSpikePage()),
  ],
);
