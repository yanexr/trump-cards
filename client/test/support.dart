import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trump_cards/core/store.dart';
import 'package:trump_cards/theme.dart';

final _shotKey = GlobalKey();

Future<void> loadFonts() async {
  final dir = '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts';
  if (Platform.environment['SHOT_DIR'] == null || !Directory(dir).existsSync()) return;
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File('$dir/$f').readAsBytesSync())));
    }
    await loader.load();
  }

  await load('FlutterTest', ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']);
  await load('Roboto', ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']);
  await load('MaterialIcons', ['materialicons-regular.otf']);
  final pubspec = File('pubspec.yaml').readAsStringSync().replaceAll('\r', '');
  for (final match in RegExp(r'- family: (\w+)\n      fonts:\n((?:        .*\n)+)').allMatches(pubspec)) {
    final loader = FontLoader(match[1]!);
    for (final asset in RegExp(r'asset: (\S+)').allMatches(match[2]!)) {
      loader.addFont(Future.value(ByteData.sublistView(File(asset[1]!).readAsBytesSync())));
    }
    await loader.load();
  }
}

Future<(Settings, Library)> setUpStore([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final library = Library(prefs);
  await library.init();
  return (Settings(prefs), library);
}

Future<void> pumpApp(
  WidgetTester tester,
  Widget home, {
  required Settings settings,
  required Library library,
  Size size = const Size(390, 844),
  bool dark = false,
  String locale = 'en',
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await EasyLocalization.ensureInitialized();
  });
  await tester.pumpWidget(
    EasyLocalization(
      key: UniqueKey(),
      supportedLocales: [Locale(locale)],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: Locale(locale),
      useOnlyLangCode: true,
      saveLocale: false,
      child: Builder(
        builder: (context) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider.value(value: library),
          ],
          child: RepaintBoundary(
            key: _shotKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              theme: buildTheme(Brightness.light),
              darkTheme: buildTheme(Brightness.dark),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: home,
            ),
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 50 && find.byType(Scaffold).evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> settle(WidgetTester tester, [int ms = 1500]) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      Duration(milliseconds: ms),
    );
  } catch (_) {}
}

Future<void> shot(WidgetTester tester, String name) async {
  if (Platform.environment['SHOT_DIR'] == null) return;
  await expectLater(find.byKey(_shotKey), matchesGoldenFile('shots/$name.png'));
}
