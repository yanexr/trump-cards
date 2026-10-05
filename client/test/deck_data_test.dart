// Checks the card deck files of the repository: that they can be read, that every card has a value for
// every attribute and that every picture exists.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trump_cards/core/config.dart';
import 'package:trump_cards/core/measures.dart';
import 'package:trump_cards/core/models.dart';

const _online = 'https://raw.githubusercontent.com/yanexr/trump-cards/main/server/data';

void checkDeck(Map<String, dynamic> json, {required String assetBase, required bool Function(String) exists}) {
  final deck = Deck.fromJson(json, assetBase: assetBase);
  expect(deck.cards.map((c) => c.id).toSet().length, deck.cards.length, reason: 'card ids of ${deck.name}');
  for (final a in deck.attributes) {
    expect(measures, contains(a.measure), reason: '${deck.name}: ${a.label}');
  }
  for (final raw in json['cards'] as List) {
    expect((raw['values'] as List).length, deck.attributes.length, reason: '${deck.name}: ${raw['name']}');
  }
  for (final path in [deck.thumbnail, deck.background, ...deck.cards.map((c) => c.image)]) {
    expect(exists(path), isTrue, reason: '${deck.name}: $path');
  }
}

void main() {
  test('the default data address points to the repository', () {
    expect(dataUrl, _online);
  });

  test('the built-in decks are complete', () {
    for (final name in ['cars', 'airplanes', 'rockets']) {
      final json = jsonDecode(File('assets/decks/$name.json').readAsStringSync()) as Map<String, dynamic>;
      checkDeck(json, assetBase: 'assets/decks/$name', exists: (path) => File(path).existsSync());
    }
  });

  test('the online decks are complete and listed', () {
    final index = jsonDecode(File('../server/data/serverCardDecks.json').readAsStringSync()) as List;
    expect(index, hasLength(9));
    for (final entry in index) {
      final path = (entry['path'] as String).replaceFirst('/refs/heads/', '/').replaceFirst(_online, '../server/data');
      final json = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      expect(json['name'], entry['name']);
      expect((json['cards'] as List).length, int.parse(entry['numberOfCards'] as String));
      checkDeck(
        json,
        assetBase: '',
        exists: (path) => path.startsWith(_online) && File(path.replaceFirst(_online, '../server/data')).existsSync(),
      );
    }
  });
}
