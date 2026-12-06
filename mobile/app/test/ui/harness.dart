import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ppfeez_mobile/app/lock.dart';
import 'package:ppfeez_mobile/app/providers.dart';
import 'package:ppfeez_mobile/app/router.dart';
import 'package:ppfeez_mobile/main.dart';

import 'fakes.dart';

/// Every UI test runs at this instant, so dates and charts never drift.
final testNow = DateTime.utc(2026, 12, 5, 12);

/// Runs [body] with the clock fixed at [testNow].
void appTest(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) => withClock(Clock.fixed(testNow), () => body(t)));

/// The seeded demo app at [location], on a phone-sized screen.
Future<ProviderContainer> pumpApp(
  WidgetTester t, {
  String location = '/',
  Size size = const Size(390, 844),
  double textScale = 1,
  Map<String, String> settings = const {},
  Authenticator? auth,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final c = ProviderContainer(overrides: fakeOverrides(auth: auth));
  addTearDown(c.dispose);
  await seedDemo(c);
  for (final e in settings.entries) {
    await c.read(actionsProvider).setSetting(e.key, e.value);
  }
  final router = buildRouter(onboarded: true)..go(location);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: PpFeezApp(router: router),
    ),
  );
  await t.pumpAndSettle();
  return c;
}

extension Db on ProviderContainer {
  Future<int> fileItemCount() async => (await read(
    databaseProvider,
  ).select(read(databaseProvider).fileItems).get()).length;
}
