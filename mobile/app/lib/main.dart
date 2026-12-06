import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'l10n/strings_ar.dart';
import 'ui/fakes/fakes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // shortcut: demo fakes on an in-memory database until sessions 3–5 replace
  // their override; then drop seedDemo and the fakes.
  final container = ProviderContainer(overrides: fakeOverrides());
  await seedDemo(container);
  final onboarded =
      await container.read(actionsProvider).setting('onboarded') == '1';
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: PpFeezApp(router: buildRouter(onboarded: onboarded)),
    ),
  );
}

class PpFeezApp extends StatelessWidget {
  const PpFeezApp({super.key, required this.router});
  final GoRouter router;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: S.appTitle,
    debugShowCheckedModeBanner: false,
    // Arabic only: RTL everywhere, Latin digits come from the formatters.
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: appTheme(),
    themeMode: ThemeMode.dark,
    routerConfig: router,
  );
}
