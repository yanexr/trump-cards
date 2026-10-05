import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/images.dart';
import 'core/store.dart';
import 'decks/card_editor.dart';
import 'decks/cards_screen.dart';
import 'decks/deck_editor.dart';
import 'decks/library_screen.dart';
import 'home/home_screen.dart';
import 'settings/about_screen.dart';
import 'settings/settings_screen.dart';
import 'settings/stats_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['fonts'], await rootBundle.loadString('assets/fonts/LICENSES.txt'));
  });
  await EasyLocalization.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await LocalImages.init();
  final library = Library(prefs);
  await library.init();

  runApp(
    EasyLocalization(
      supportedLocales: [for (final code in languages.keys) Locale(code)],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      useOnlyLangCode: true,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => Settings(prefs)),
          ChangeNotifierProvider.value(value: library),
        ],
        child: const App(),
      ),
    ),
  );
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Trump Cards',
    debugShowCheckedModeBanner: false,
    builder: (context, child) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        ),
        child: child!,
      );
    },
    scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
    localizationsDelegates: context.localizationDelegates,
    supportedLocales: context.supportedLocales,
    locale: context.locale,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: context.select<Settings, ThemeMode>((s) => s.themeMode),
    home: const HomeScreen(),
    routes: {
      '/about': (_) => const AboutScreen(),
      '/statistics': (_) => const StatsScreen(),
      '/settings': (_) => const SettingsScreen(),
      '/cards': (_) => const CardsScreen(),
      '/card-editor': (_) => const CardEditorScreen(),
      '/card-deck-editor': (_) => const DeckEditorScreen(),
      '/card-deck-library': (_) => const LibraryScreen(),
    },
  );
}
