import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reminder_app/app/pro_providers.dart';
import 'package:reminder_app/features/pro/pro_page.dart';
import 'package:reminder_app/features/pro/themes_page.dart';
import 'package:reminder_app/app/app_services.dart';
import 'package:reminder_app/app/providers.dart';
import 'package:reminder_app/app/update_provider.dart';
import 'package:reminder_app/data/app_database.dart';
import 'package:reminder_app/data/prefs_repository.dart';
import 'package:reminder_app/main.dart';
import 'package:reminder_app/ui/theme_backdrop.dart';
import 'package:reminder_app/ui/themes.dart';

import '../services/reminder_service_test.dart' show FakeGateway;
import 'home_flow_test.dart' show settleUntil;

Future<AppDatabase> _pumpHome(
  WidgetTester tester, {
  required bool pro,
  String theme = 'christmas',
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final db = AppDatabase(NativeDatabase.memory());
  final services = (await tester.runAsync(() async {
    final s = await AppServices.start(db: db, gateway: FakeGateway());
    await s.prefs.set(PrefKeys.onboarded, true);
    await s.prefs.set('first_done_shown', true);
    await s.prefs.set('notif_asked', true);
    await s.prefs.set(PrefKeys.proOwned, pro);
    await s.prefs.set(PrefKeys.appTheme, theme);
    for (final e in prefs.entries) {
      await s.prefs.set(e.key, e.value);
    }
    return s;
  }))!;
  await tester.pumpWidget(
    ProviderScope(overrides: [servicesProvider.overrideWithValue(services)], child: const ReminderApp()),
  );
  await settleUntil(tester, () => find.text('Nothing to remember… yet').evaluate().isNotEmpty);
  return db;
}

Future<void> _close(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  final closed = db.close();
  await tester.pump(const Duration(seconds: 1));
  await closed;
}

void main() {
  testWidgets('THM-3 with Pro, the Schedule view shows the theme scene and particles', (tester) async {
    final db = await _pumpHome(tester, pro: true);
    expect(find.byType(ThemeBackdrop), findsOneWidget);
    expect(find.image(const AssetImage('assets/themes/christmas-light.png')), findsOneWidget);
    expect(find.byType(ParticleField), findsOneWidget);
    await _close(tester, db);
  });

  testWidgets('PRO-7 without Pro a saved Pro theme falls back to Classic', (tester) async {
    final db = await _pumpHome(tester, pro: false);
    expect(find.byType(ThemeBackdrop), findsNothing);
    final art = Theme.of(tester.element(find.byType(Scaffold).first)).extension<ThemeArt>()!;
    expect(art.id, ThemeId.classic);
    await _close(tester, db);
  });

  testWidgets('THM-2 Night Sky shows its dark scene in the light setting', (tester) async {
    final db = await _pumpHome(tester, pro: true, theme: 'nightSky');
    expect(find.image(const AssetImage('assets/themes/nightSky-dark.png')), findsOneWidget);
    await _close(tester, db);
  });

  Future<void> openThemes(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/settings/themes');
    await settleUntil(tester, () => find.byType(ThemesPage).evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('THM-7 without Pro a Pro theme card opens the Pro screen', (tester) async {
    final db = await _pumpHome(tester, pro: false, theme: 'classic');
    await openThemes(tester);
    await tester.scrollUntilVisible(find.text('Sakura'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Sakura'));
    await settleUntil(tester, () => find.byType(ProPage).evaluate().isNotEmpty);
    expect(find.text('Make it yours'), findsOneWidget);
    await _close(tester, db);
  });

  testWidgets('THM-7 with Pro a theme card applies at once', (tester) async {
    final db = await _pumpHome(tester, pro: true, theme: 'classic');
    await openThemes(tester);
    await tester.scrollUntilVisible(find.text('Medieval'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Medieval'));
    await tester.pump(const Duration(seconds: 1));
    final container = ProviderScope.containerOf(tester.element(find.byType(ThemesPage)));
    expect(container.read(chosenThemeProvider), ThemeId.medieval);
    expect(find.byType(ProPage), findsNothing);
    await _close(tester, db);
  });

  testWidgets('THM-1 a free theme (Ocean) shows its scene without Pro', (tester) async {
    final db = await _pumpHome(tester, pro: false, theme: 'ocean');
    expect(find.image(const AssetImage('assets/themes/ocean-light.png')), findsOneWidget);
    await _close(tester, db);
  });

  testWidgets('THM-8 a free icon (Autumn) is kept without Pro', (tester) async {
    final db = await _pumpHome(tester, pro: false, theme: 'autumn');
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    expect(container.read(appIconProvider), ThemeId.autumn);
    await _close(tester, db);
  });

  testWidgets('THM-8 a Pro icon picked by hand falls back to Classic without Pro', (tester) async {
    final db = await _pumpHome(
      tester,
      pro: false,
      theme: 'classic',
      prefs: {PrefKeys.iconMatchesTheme: false, PrefKeys.appIcon: 'sakura'},
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    expect(container.read(appIconProvider), ThemeId.classic);
    await _close(tester, db);
  });

  testWidgets('THM-9 the top-bar paintbrush opens Themes', (tester) async {
    final db = await _pumpHome(tester, pro: false, theme: 'classic');
    await tester.tap(find.byTooltip('Themes'));
    await settleUntil(tester, () => find.byType(ThemesPage).evaluate().isNotEmpty);
    expect(find.text('Make it yours'), findsNothing);
    await _close(tester, db);
  });

  testWidgets('PRO-9 after onboarding: Themes as Make it yours, Done goes Home', (tester) async {
    final db = await _pumpHome(tester, pro: false, theme: 'classic');
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/themes?first=1');
    await settleUntil(tester, () => find.byType(ThemesPage).evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Make it yours'), findsOneWidget);
    expect(find.byType(ProPage), findsNothing);
    await tester.tap(find.text('Done'));
    await settleUntil(tester, () => find.byType(ThemesPage).evaluate().isEmpty);
    expect(find.text('Nothing to remember… yet'), findsOneWidget);
    await _close(tester, db);
  });

  testWidgets('THM-5 a preview recolors the app and the bar shows the countdown', (tester) async {
    final db = await _pumpHome(tester, pro: false, theme: 'classic');
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    container.read(previewProvider.notifier).start(ThemeId.sakura);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Previewing Sakura'), findsOneWidget);
    expect(find.image(const AssetImage('assets/themes/sakura-light.png')), findsOneWidget);
    container.read(previewProvider.notifier).clear();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ThemeBackdrop), findsNothing);
    await _close(tester, db);
  });

  testWidgets('UPD-3 a downloaded update shows the Restart banner on Schedule', (tester) async {
    final db = await _pumpHome(tester, pro: false, theme: 'classic');
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    container.read(updateProvider.notifier).downloaded();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Update downloaded — restart to finish.'), findsOneWidget);
    expect(find.text('Restart'), findsOneWidget);
    await _close(tester, db);
  });
}
