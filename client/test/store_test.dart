import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trump_cards/core/models.dart';
import 'package:trump_cards/core/store.dart';

import 'support.dart';

const _userDeck = {
  'id': 123456789,
  'name': 'Fruits',
  'thumbnailPath': 'thumbnail.webp',
  'backgroundPath': 'colored.jpg',
  'characteristics': [
    {'measurementType': 'mass', 'isHigherBetter': true, 'label': 'Weight'},
  ],
  'cards': [
    {
      'id': 0,
      'name': 'Apple',
      'subtitle': '',
      'imagePath': 'https',
      'imageAttr': '',
      'imageLic': '',
      'values': [0.2],
    },
  ],
};

const _extraCar = {
  'id': -1,
  'name': 'My car',
  'subtitle': '2020',
  'imagePath': 'data:image/jpeg;base64,AAAA',
  'imageAttr': '',
  'imageLic': '',
  'values': [100, 200, 1000, 5, 10000],
};

void main() {
  late Library library;
  late Settings settings;
  late SharedPreferences prefs;

  Future<void> start([Map<String, Object> values = const {}]) async {
    (settings, library) = await setUpStore(values);
    prefs = await SharedPreferences.getInstance();
  }

  testWidgets('keeps the data of earlier app versions', (tester) async {
    await start({
      'gameCardDeck123456789': jsonEncode(_userDeck),
      'gameCards0': jsonEncode([_extraCar]),
      'username': 'Yannick',
      'points': 40,
      'highscore': 15,
      'wonGames': 5,
      'lostGames': 3,
      'themeMode': 2,
      'cardDesign': 4,
      'velocityUnit': 2,
      'temperatureUnit': 1,
    });
    expect(library.user.single.name, 'Fruits');
    expect(library.user.single.count, 1);

    final cars = await library.open(library.bundled.first);
    expect(cars.name, 'Cars');
    expect(cars.cards.any((c) => c.id == -1 && c.name == 'My car'), isTrue);
    expect(cars.cards.first.image, startsWith('assets/decks/cars/'));

    expect(settings.username, 'Yannick');
    expect((settings.points, settings.highscore, settings.wins, settings.losses), (40, 15, 5, 3));
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.unit('velocity').symbol, 'mph');
    expect(settings.unit('temperature').symbol, '°F');
    expect(settings.unit('power').symbol, 'kW');
  });

  testWidgets('new cards keep the custom cards of earlier versions', (tester) async {
    await start({
      'gameCards0': jsonEncode([_extraCar]),
      'gameCardDeck123456789': jsonEncode(_userDeck),
    });
    expect(library.deck.nextCardId(), -2);
    await library.saveCard(GameCard(id: library.deck.nextCardId(), name: 'New car', values: const [1, 2, 3, 4, 5]));
    final stored = jsonDecode(prefs.getString('gameCards0')!) as List;
    expect(stored.map((c) => c['id']), [-1, -2]);
    expect(stored.first['imagePath'], startsWith('data:image/jpeg'));

    final fruits = await library.open(library.user.single);
    expect(fruits.userCreated, isTrue);
    expect(fruits.background, 'assets/images/colored.jpg');
    expect(fruits.cover, fruits.cards.first.image);
  });

  testWidgets('creates, edits and deletes a deck and its cards', (tester) async {
    await start();
    var deck = library.newDeck('Planets', '', const [
      Attribute(label: 'Moons', measure: 'count', higherIsBetter: true),
    ]);
    await library.saveDeck(deck);
    expect(library.deck.name, 'Planets');
    expect(library.user.single.key, library.selectedKey);

    await library.saveCard(const GameCard(id: 0, name: 'Earth', values: [1]));
    await library.saveCard(const GameCard(id: -1, name: 'Mars', values: [2]));
    await library.saveCard(const GameCard(id: 0, name: 'Earth!', values: [1]));
    expect(library.deck.cards.map((c) => c.name), ['Earth!', 'Mars']);
    expect(library.deck.nextCardId(), -2);

    final saved = await library.open(library.user.single);
    expect(saved.cards.length, 2);

    await library.deleteCard(library.deck.cards.first);
    expect(library.deck.cards.single.name, 'Mars');

    await library.deleteDeck(library.user.single);
    expect(library.user, isEmpty);
    expect(library.deck.name, 'Cars');
    expect(prefs.getKeys().where((k) => k.startsWith('gameCardDeck')), isEmpty);
  });

  testWidgets('stores cards added to a built-in deck separately', (tester) async {
    await start();
    final before = library.deck.cards.length;
    await library.saveCard(const GameCard(id: -5, name: 'Mine', values: [1, 2, 3, 4, 5]));
    expect(library.deck.cards.length, before + 1);
    expect(jsonDecode(prefs.getString('gameCards0')!), hasLength(1));

    await library.deleteCard(library.deck.cards.last);
    expect(jsonDecode(prefs.getString('gameCards0')!), isEmpty);
  });

  testWidgets('exports and imports a deck', (tester) async {
    await start({'gameCardDeck123456789': jsonEncode(_userDeck)});
    final deck = await library.open(library.user.single);
    final json = await library.exportJson(deck);
    expect(jsonDecode(json)['cards'], hasLength(1));
    expect(library.exportCsv(deck), contains('"Weight (kg)"'));

    await library.importDeck(json);
    expect(library.user.length, 2);
    expect(library.user.map((e) => e.name), everyElement('Fruits'));
    expect(library.deck.userCreated, isTrue);
    expect(library.deck.id, isNot(123456789));
  });

  testWidgets('remembers the selected deck and the player statistics', (tester) async {
    await start();
    await library.select(library.bundled[1]);
    expect(prefs.getString('selectedDeck'), 'bundled:assets/decks/airplanes.json');

    await settings.recordGame(won: true, points: 12);
    await settings.recordGame(won: false, points: 0);
    await settings.recordGame(won: true, points: 5);
    expect((settings.wins, settings.losses, settings.points, settings.highscore), (2, 1, 17, 12));

    await settings.setCardDesign(3);
    expect(prefs.getInt('cardDesign'), 3);
  });
}
