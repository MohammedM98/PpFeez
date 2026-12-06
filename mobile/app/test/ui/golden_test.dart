import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ppfeez_mobile/main.dart';

import 'harness.dart';

/// Every screen on demo data (SPEC §12): a regular phone, and a small phone with
/// text at 130% (a layout overflow fails the test).
void main() {
  const screens = {
    'home': '/',
    'transfers': '/transfers',
    'files': '/files',
    'file': '/file/1',
    'txn': '/txn/1',
    'payment': '/payment',
    'customers': '/customers',
    'account': '/account',
    'welcome': '/welcome',
  };
  for (final MapEntry(key: name, value: path) in screens.entries) {
    appTest('golden $name', (t) async {
      await pumpApp(t, location: path);
      await expectLater(
        find.byType(PpFeezApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  }
  for (final name in ['home', 'transfers', 'file', 'txn', 'payment']) {
    appTest('golden $name, small phone, text 130%', (t) async {
      await pumpApp(
        t,
        location: screens[name]!,
        size: const Size(360, 740),
        textScale: 1.3,
      );
      await expectLater(
        find.byType(PpFeezApp),
        matchesGoldenFile('goldens/${name}_small_130.png'),
      );
    });
  }
}
