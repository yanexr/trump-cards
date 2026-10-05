import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trump_cards/core/measures.dart';
import 'package:trump_cards/core/models.dart';

const _legacy = '''
{
  "id": 123456789, "name": "My deck", "thumbnailPath": "thumbnail.webp", "backgroundPath": "colored.jpg",
  "characteristics": [{"measurementType": "velocity", "isHigherBetter": true, "label": "Speed"}],
  "cards": [
    {"id": 0, "name": "Url", "subtitle": "", "imagePath": "https://example.com/a.jpg", "imageAttr": "", "imageLic": "", "values": [100]},
    {"id": -1, "name": "Broken", "subtitle": "x", "imagePath": "https", "imageAttr": "", "imageLic": "", "values": [3.5]},
    {"id": -2, "name": "Embedded", "subtitle": "", "imagePath": "data:image/jpeg;base64,AAAA", "imageAttr": "", "imageLic": "", "values": [1]}
  ]
}''';

void main() {
  group('Deck JSON', () {
    test('reads decks saved by earlier versions', () {
      final deck = Deck.fromJson(jsonDecode(_legacy) as Map<String, dynamic>, userCreated: true);
      expect(deck.cards.map((c) => c.id), [0, -1, -2]);
      expect(deck.cards[0].image, 'https://example.com/a.jpg');
      expect(deck.cards[2].image, startsWith('data:image/jpeg'));
      expect(deck.cards.every((c) => c.isUserCreated), isTrue);
      expect(deck.attributes.single.measure, 'velocity');
    });

    test('keeps the file format when saving', () {
      final deck = Deck.fromJson(jsonDecode(_legacy) as Map<String, dynamic>);
      final json = deck.toJson();
      expect(json.keys, containsAll(['id', 'name', 'thumbnailPath', 'backgroundPath', 'characteristics', 'cards']));
      expect(
        (json['cards'] as List).first.keys,
        containsAll(['id', 'name', 'subtitle', 'imagePath', 'imageAttr', 'imageLic', 'values']),
      );
      expect(Deck.fromJson(jsonDecode(jsonEncode(deck)) as Map<String, dynamic>).cards.length, 3);
    });

    test('resolves bundled images relative to the deck folder', () {
      const json =
          '{"id":1,"name":"A","thumbnailPath":"thumbnail.webp","backgroundPath":"https://x/y.jpg",'
          '"characteristics":[],"cards":[{"id":1,"name":"C","imagePath":"c.webp","values":[]}]}';
      final deck = Deck.fromJson(jsonDecode(json) as Map<String, dynamic>, assetBase: 'assets/decks/a');
      expect(deck.thumbnail, 'assets/decks/a/thumbnail.webp');
      expect(deck.background, 'https://x/y.jpg');
      expect(deck.cards.single.image, 'assets/decks/a/c.webp');
    });

    test('pads values of cards that have fewer values than attributes', () {
      final deck = Deck.fromJson({
        'id': 1,
        'name': 'A',
        'characteristics': [
          {'measurementType': 'count', 'isHigherBetter': true, 'label': 'A'},
          {'measurementType': 'count', 'isHigherBetter': true, 'label': 'B'},
        ],
        'cards': [
          {
            'id': 1,
            'name': 'C',
            'values': [1],
          },
        ],
      });
      expect(deck.cards.single.values, [1, 0]);
    });

    test('new cards get ids below one', () {
      final deck = Deck.fromJson(jsonDecode(_legacy) as Map<String, dynamic>);
      expect(deck.nextCardId(), -3);
      expect(deck.withCards(const []).nextCardId(), 0);
    });
  });

  group('strength', () {
    final deck = Deck(
      id: 1,
      name: 'T',
      attributes: const [
        Attribute(label: 'High', measure: 'count', higherIsBetter: true),
        Attribute(label: 'Low', measure: 'count', higherIsBetter: false),
      ],
      cards: [
        for (var i = 1; i <= 4; i++) GameCard(id: i, name: '$i', values: [i.toDouble(), i.toDouble()]),
      ],
    );

    test('is higher for better values', () {
      expect(deck.strength(0, 4), greaterThan(deck.strength(0, 1)));
      expect(deck.strength(1, 1), greaterThan(deck.strength(1, 4)));
      expect(deck.strength(0, 4), 0.875);
    });
  });

  group('units', () {
    test('converts temperatures with an offset', () {
      final fahrenheit = measures['temperature']!.units[1];
      expect(fahrenheit.fromBase(100), 212);
      expect(fahrenheit.toBase(32), 0);
      expect(measures['temperature']!.units[2].fromBase(0), 273.15);
    });

    test('round trips every unit', () {
      for (final measure in measures.values) {
        for (final unit in measure.units) {
          expect(unit.toBase(unit.fromBase(123.456)), closeTo(123.456, 1e-6));
        }
      }
    });

    test('keeps the order of the units that settings refer to by index', () {
      expect(measures['velocity']!.units.map((u) => u.symbol), ['km/h', 'm/s', 'mph', 'ft/s', 'kn', 'Ma']);
      expect(measures['currency']!.units.first.symbol, '€');
      expect(
        measures.keys,
        containsAll([
          'power', 'force', 'velocity', 'mass', 'clockTime', 'calendarTime', 'currency', 'dimension', //
          'count', 'density', 'percentage', 'temperature', 'volume', 'longDistance', 'highMass',
        ]),
      );
    });

    test('formats numbers for reading', () {
      expect(formatNumber(1630, 'en'), '1,630');
      expect(formatNumber(1630, 'de'), '1.630');
      expect(formatNumber(3.6, 'en'), '3.6');
      expect(formatNumber(0.0125, 'en'), '0.0125');
      expect(formatNumber(12.34, 'en'), '12.3');
      expect(formatNumber(1.5e6, 'en'), '1.5M');
      expect(formatNumber(0, 'en'), '0');
    });
  });
}
