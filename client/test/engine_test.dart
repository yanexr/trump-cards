import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trump_cards/core/models.dart';
import 'package:trump_cards/game/engine.dart';
import 'package:trump_cards/game/session.dart';

GameCard card(int id, List<double> values) => GameCard(id: id, name: 'Card $id', values: values);

Deck deckOf(List<GameCard> cards) => Deck(
  id: 1,
  name: 'Test',
  attributes: const [
    Attribute(label: 'Speed', measure: 'velocity', higherIsBetter: true),
    Attribute(label: 'Price', measure: 'currency', higherIsBetter: false),
  ],
  cards: cards,
);

Game gameOf(List<List<GameCard>> hands) {
  final deck = deckOf([for (final h in hands) ...h]);
  return Game(deck, [
    for (var i = 0; i < hands.length; i++) Player('P$i', hand: [...hands[i]]),
  ]);
}

void main() {
  group('Game', () {
    test('the highest value wins when higher is better', () {
      final game = gameOf([
        [
          card(1, [100, 5]),
          card(2, [10, 5]),
        ],
        [
          card(3, [200, 5]),
          card(4, [10, 5]),
        ],
      ]);
      final round = game.play(0);
      expect(round.winner, 1);
      expect(game.players[1].hand.map((c) => c.id), [4, 3, 1]);
      expect(game.players[0].hand.map((c) => c.id), [2]);
      expect(game.turn, 1);
      expect(game.players[0].roundsLost, 1);
    });

    test('the lowest value wins when lower is better', () {
      final game = gameOf([
        [
          card(1, [0, 5]),
          card(2, [0, 1]),
        ],
        [
          card(3, [0, 9]),
          card(4, [0, 1]),
        ],
      ]);
      expect(game.play(1).winner, 0);
    });

    test('a tie returns every card to its owner', () {
      final game = gameOf([
        [
          card(1, [100, 5]),
          card(2, [1, 1]),
        ],
        [
          card(3, [100, 5]),
          card(4, [1, 1]),
        ],
      ]);
      final round = game.play(0);
      expect(round.isDraw, isTrue);
      expect(game.players[0].hand.map((c) => c.id), [2, 1]);
      expect(game.players[1].hand.map((c) => c.id), [4, 3]);
      expect(game.turn, 0);
    });

    test('with several players only the best card wins', () {
      final game = gameOf([
        [
          card(1, [10, 1]),
          card(5, [0, 0]),
        ],
        [
          card(2, [30, 1]),
          card(6, [0, 0]),
        ],
        [
          card(3, [20, 1]),
          card(7, [0, 0]),
        ],
      ]);
      final round = game.play(0);
      expect(round.winner, 1);
      expect(game.players[1].hand.length, 4);
      expect(round.countsBefore, [2, 2, 2]);
    });

    test('the game ends when one player has all cards', () {
      final game = gameOf([
        [
          card(1, [100, 1]),
        ],
        [
          card(2, [1, 1]),
        ],
      ]);
      expect(game.isOver, isFalse);
      game.play(0);
      expect(game.isOver, isTrue);
      expect(game.winner, 0);
    });

    test('a player who leaves is out and the turn moves on', () {
      final game = gameOf([
        [
          card(1, [1, 1]),
        ],
        [
          card(2, [1, 1]),
        ],
        [
          card(3, [1, 1]),
        ],
      ])..turn = 1;
      game.leave(1);
      expect(game.alive, [0, 2]);
      expect(game.turn, 2);
      game.leave(2);
      expect(game.isOver, isTrue);
      expect(game.winner, 0);
    });

    test('dealing gives every player different cards', () {
      final deck = deckOf([
        for (var i = 1; i <= 20; i++) card(i, [i.toDouble(), 1]),
      ]);
      final game = Game.deal(deck, [Player('A'), Player('B')], 8, random: Random(1));
      final ids = [for (final p in game.players) ...p.hand.map((c) => c.id)];
      expect(ids.toSet().length, 16);
      expect(game.deck.cards.length, 16);
      expect(game.totalCards, 16);
    });
  });

  group('Bot', () {
    final cards = [
      for (var i = 1; i <= 10; i++) card(i, [i * 10.0, 100.0 - i]),
    ];

    Game botGame(GameCard botCard) => Game(deckOf([...cards, botCard]), [
      Player('Bot', hand: [botCard]),
      Player('Human', hand: [cards.first]),
    ]);

    test('hard always picks the strongest attribute', () {
      expect(pickAttribute(botGame(card(98, [1000, 99])), 0, Difficulty.hard), 0);
      expect(pickAttribute(botGame(card(97, [1, 0])), 0, Difficulty.hard), 1);
    });

    test('the lowest and highest level look at the cards of the opponent', () {
      final human = card(50, [200, 99]);
      final bot = card(51, [150, 95]);
      final game = Game(deckOf([...cards, human, bot]), [
        Player('Bot', hand: [bot]),
        Player('Human', hand: [human]),
      ]);
      expect(pickAttribute(game, 0, Difficulty.hard), 0);
      for (var i = 0; i < 20; i++) {
        expect(pickAttribute(game, 0, Difficulty.veryHard, Random(i)), 1);
        expect(pickAttribute(game, 0, Difficulty.veryEasy, Random(i)), 0);
      }
    });

    test('easy is random and normal prefers strong attributes', () {
      final game = botGame(card(98, [1000, 99]));
      final picks = [for (var i = 0; i < 300; i++) pickAttribute(game, 0, Difficulty.normal, Random(i))];
      expect(picks.where((p) => p == 0).length, greaterThan(200));
      final easy = {for (var i = 0; i < 100; i++) pickAttribute(game, 0, Difficulty.easy, Random(i))};
      expect(easy, {0, 1});
    });
  });

  group('LocalSession', () {
    test('walks through picking, revealing and the next round', () {
      final game = gameOf([
        [
          card(1, [100, 5]),
          card(2, [10, 5]),
        ],
        [
          card(3, [50, 5]),
          card(4, [10, 5]),
        ],
      ]);
      final session = LocalSession(game, level: Difficulty.easy);
      expect(session.canChoose, isTrue);
      session.choose(0);
      expect(session.phase, Phase.picked);
      expect(session.canChoose, isFalse);
      session.reveal();
      expect(session.phase, Phase.reveal);
      expect(session.round!.winner, 0);
      session.next();
      expect(session.phase, Phase.choosing);
      expect(session.number, 2);
      session.dispose();
    });

    test('choices that arrive during a round wait for their turn', () {
      final game = gameOf([
        [
          card(1, [100, 5]),
          card(2, [10, 5]),
          card(5, [10, 5]),
        ],
        [
          card(3, [50, 5]),
          card(4, [90, 5]),
          card(6, [10, 5]),
        ],
      ]);
      final session = LocalSession(game, level: Difficulty.easy);
      session.receive(0, 0);
      session.receive(0, 0);
      expect(session.number, 1);
      session.reveal();
      session.next();
      expect(session.phase, Phase.picked);
      expect(session.number, 2);
      session.dispose();
    });

    test('hot seat asks to hand over the device when the turn changes', () {
      final game = gameOf([
        [
          card(1, [1, 5]),
          card(2, [10, 5]),
        ],
        [
          card(3, [50, 5]),
          card(4, [90, 5]),
        ],
      ]);
      final session = LocalSession(game);
      expect(session.handover, isFalse);
      session.choose(0);
      session.reveal();
      session.next();
      expect(session.handover, isTrue);
      expect(session.viewer, 1);
      session.dispose();
    });

    test('scores the winner by the rounds that were not lost', () {
      final game = gameOf([
        [
          card(1, [100, 5]),
        ],
        [
          card(3, [50, 5]),
        ],
      ]);
      final session = LocalSession(game, level: Difficulty.easy);
      session.choose(0);
      session.reveal();
      session.next();
      expect(session.phase, Phase.over);
      expect(session.won, isTrue);
      expect(session.points, 2);
      session.dispose();
    });
  });
}
