import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/lock.dart';
import 'app/providers.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'l10n/strings_ar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  container.listen(
    settingProvider(flagSecureKey),
    (_, v) => setSecureWindow(v.value == '1'),
    fireImmediately: true,
  );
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
    builder: (_, child) => AppLock(child: child!),
  );
}
