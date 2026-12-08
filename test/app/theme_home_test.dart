import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_app/app/app_services.dart';
import 'package:reminder_app/app/providers.dart';
import 'package:reminder_app/data/app_database.dart';
import 'package:reminder_app/data/prefs_repository.dart';
import 'package:reminder_app/main.dart';
import 'package:reminder_app/ui/theme_backdrop.dart';
import 'package:reminder_app/ui/themes.dart';

import '../services/reminder_service_test.dart' show FakeGateway;
import 'home_flow_test.dart' show settleUntil;

Future<AppDatabase> _pumpHome(WidgetTester tester, {required bool pro, String theme = 'christmas'}) async {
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
}
