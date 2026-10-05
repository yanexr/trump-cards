<div align="center">
  <img src="./images/app-logo-rounded.png" alt="logo" width="150" height="auto" />
  <h1>Trump Cards</h1>
  <p>
    <a href="https://play.google.com/store/apps/details?id=com.yedesign.card_game"><img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" height="60" align="middle" /></a>
    &nbsp;
    <a href="https://apps.apple.com/app/id6819394381"><img src="https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/black/en-us" alt="Download on the App Store" height="40" align="middle" /></a>
    &nbsp;&nbsp;&nbsp;
    <a href="https://yanexr.github.io/trump-cards"><img src="./images/web-badge.svg" alt="Play on the Web" height="40" align="middle" /></a>
  </p>
</div>

**Trump Cards** is a _super-trump_ or _trump-quartet_ card game like _Top Trumps_, where players compare numerical values of various attributes (e.g., speed, power) on their cards. Players take turns selecting a category and comparing the chosen attribute. The player with the highest value wins the round and collects the opponents' cards. The player who has all the cards at the end of the game wins.

<div align="center">
  <img src="./images/screenshots.webp" alt="screenshots" />
</div>

## Features

- 12 card decks: Cars, Airplanes and Rockets are built in, nine more are loaded online
- Singleplayer against the computer on five levels, pass-and-play on one device, two players with two phones (no internet), online games with friends (code) or against a random opponent
- Strength hints show how good each value is compared to the other cards
- Card and deck editor: your own decks, cards for the built-in decks, your own photos, automatic pictures from Wikimedia Commons, import and export (JSON, CSV) of every deck
- 19 card designs, light and dark theme, 13 languages, metric and imperial units
- Runs on Android, iOS and the web

## Project

| Folder | Content |
| --- | --- |
| [`client/`](client) | The app (Flutter) |
| [`server/`](server) | The relay server for online games (Python, WebSockets) and the online card decks in [`server/data/`](server/data) |

See the README files of the two folders to build and run them.

## Card decks

A deck is a JSON file:

```json
{
  "id": 3,
  "name": "Animals",
  "thumbnailPath": "https://…/thumbnail.webp",
  "backgroundPath": "https://…/background.webp",
  "characteristics": [
    { "measurementType": "velocity", "isHigherBetter": true, "label": "Top Speed" }
  ],
  "cards": [
    {
      "id": 1,
      "name": "Cheetah",
      "subtitle": "Sub-Saharan Africa",
      "imagePath": "https://…/cheetah.webp",
      "imageAttr": "Author, CC BY-SA 4.0, via Wikimedia Commons",
      "imageLic": "https://creativecommons.org/licenses/by-sa/4.0/",
      "values": [104]
    }
  ]
}
```

- `measurementType` is one of `power`, `force`, `velocity`, `mass`, `clockTime`, `calendarTime`, `currency`, `dimension`, `count`, `density`, `percentage`, `temperature`, `volume`, `longDistance`, `highMass`. Values are stored in the first unit of the type (see [`measures.dart`](client/lib/core/measures.dart)) and shown in the unit the player chose.
- `imagePath` is a web address, a data URL, or a file name relative to the deck's asset folder (built-in decks).
- The online decks live in [`server/data/`](server/data): add the deck JSON, put its pictures in `server/data/images/<deck>/` (about 960 px wide, WebP) and list the deck in [`serverCardDecks.json`](server/data/serverCardDecks.json).
- Built-in decks are in [`client/assets/decks/`](client/assets/decks) and listed in `Library` ([`store.dart`](client/lib/core/store.dart)).

Decks can also be created in the app and imported from or exported to JSON.

## Web

```bash
cd client
flutter build web --base-href /trump-cards/
```

serves from any static host below `/trump-cards/` (GitHub Pages: copy `build/web` to `docs/`).

## License

[MIT](LICENSE). The pictures of the card decks have their own licenses, listed on each card.
