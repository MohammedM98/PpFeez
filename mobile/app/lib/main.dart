import 'package:material_ui/material_ui.dart';

import 'l10n/strings_ar.dart';

void main() => runApp(const PpFeezApp());

class PpFeezApp extends StatelessWidget {
  const PpFeezApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: S.appTitle,
      debugShowCheckedModeBanner: false,
      // Arabic only: RTL everywhere, Latin digits come from the formatters.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF2F6BFF),
      ),
      // Placeholder until the design session builds the screens (SPEC §8, §9).
      home: const Scaffold(body: Center(child: Text(S.comingSoon))),
    );
  }
}
