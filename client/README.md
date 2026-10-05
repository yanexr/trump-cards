# Trump Cards – Client

The app, written with Flutter (Android, iOS, web).

## Run

```bash
flutter pub get
flutter run                                   # connects to the default server
flutter run --dart-define=WS_URL=ws://localhost:8000   # your own server (see ../server)
flutter test
SHOT_DIR=1 flutter test test/screens_test.dart --update-goldens   # renders every screen to test/shots
```

`--dart-define=DATA_URL=…` changes where the online card decks are loaded from (default: `server/data` of this repository on GitHub).

## Structure

```
lib/
  main.dart              start-up, providers, theme
  theme.dart             colors and component themes
  ui.dart                small shared helpers and widgets
  core/                  models (cards, decks), units, storage, images, Wikipedia/Commons
  cards/                 the card widget and the card designs (card_style.dart)
  game/                  rules and computer player (engine), round flow (session),
                         game screen, two-device mode (duo), network client (online)
  home/                  main menu, game setup, multiplayer menu and lobby
  decks/                 deck library, card browser, deck and card editor
  settings/              settings, statistics, about and how to play
assets/
  decks/                 built-in decks with their pictures
  translations/          one JSON file per language
  fonts/                 app font and fonts of the card designs (OFL, Apache)
```

- **Rules.** `Game` in `game/engine.dart` is a plain Dart class. Singleplayer, pass-and-play and online games all run on it; in online games every device applies the same choices in the same order. The two-device mode (`game/duo_screen.dart`) only counts cards: nobody receives the cards of the other.
- **Card designs.** A design in `cards/card_style.dart` is data: frame and face (colors, gradients or textures), fonts, where the name sits and how the rows look. The order of the designs is stored as an index, so new designs are appended.
- **Saved data.** Settings, statistics, custom decks and cards are stored in `shared_preferences` under the same keys as in version 1. Photos for cards are saved as files in the app's storage (as data URLs on the web); older decks with embedded images and web links keep working.
- **Translations.** `assets/translations/*.json` (nested keys, `{}` for values). Card attribute names, units and deck names are looked up under `labels.`, `units.` and `decks.`; texts without a translation are shown as they are. `flutter test` checks that every language has all texts and placeholders.

## Release

`pubspec.yaml` holds the version; the build number is the Android `versionCode`. The Android release is signed with `android/key.properties`, otherwise with the debug key. The iOS bundle identifier is `com.yedesign.cardGame`.
