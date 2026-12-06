import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Real fonts (not Ahem) so goldens show the actual Arabic/Latin rendering, and a
/// small tolerance so anti-aliasing differences between machines do not fail CI.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  for (final (family, files) in [
    ('Inter', ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold']),
    (
      'IBM Plex Sans Arabic',
      [
        'IBMPlexSansArabic-Regular',
        'IBMPlexSansArabic-Medium',
        'IBMPlexSansArabic-SemiBold',
        'IBMPlexSansArabic-Bold',
      ],
    ),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
  await (FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      ))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  if (goldenFileComparator case final LocalFileComparator c) {
    goldenFileComparator = _Tolerant(Uri.parse('${c.basedir}x_test.dart'));
  }
  await testMain();
}

class _Tolerant extends LocalFileComparator {
  _Tolerant(super.testFile);

  @override
  Future<bool> compare(Uint8List image, Uri golden) async {
    final r = await GoldenFileComparator.compareLists(
      image,
      await getGoldenBytes(golden),
    );
    if (r.passed || r.diffPercent <= 0.005) return true;
    throw FlutterError(await generateFailureOutput(r, golden, basedir));
  }
}
