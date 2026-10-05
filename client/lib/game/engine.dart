import 'dart:math';

import '../core/models.dart';

enum Difficulty { veryEasy, easy, normal, hard, veryHard }

class Player {
  Player(this.name, {List<GameCard>? hand, this.bot = false}) : hand = hand ?? [];

  final String name;
  final bool bot;
  final List<GameCard> hand;
  int roundsLost = 0;
}

class Round {
  const Round({
    required this.chooser,
    required this.attribute,
    required this.played,
    required this.winner,
    required this.countsBefore,
  });

  final int chooser;
  final int attribute;
  final Map<int, GameCard> played;
  final int? winner;
  final List<int> countsBefore;

  bool get isDraw => winner == null;
}

/// The rules of the game. Every client of an online game applies the same
/// sequence of choices to this class and therefore ends up in the same state.
class Game {
  Game(this.deck, this.players, {this.turn = 0}) : totalCards = players.fold(0, (sum, p) => sum + p.hand.length);

  /// Deals [perPlayer] random cards to everyone. The game only knows the cards
  /// that were dealt.
  factory Game.deal(Deck deck, List<Player> players, int perPlayer, {Random? random}) {
    final cards = [...deck.cards]..shuffle(random);
    for (var i = 0; i < players.length; i++) {
      players[i].hand.addAll(cards.skip(i * perPlayer).take(perPlayer));
    }
    return Game(deck.withCards([for (final p in players) ...p.hand]), players);
  }

  final Deck deck;
  final List<Player> players;
  final int totalCards;
  int turn;

  List<int> get counts => [for (final p in players) p.hand.length];

  List<int> get alive => [
    for (var i = 0; i < players.length; i++)
      if (players[i].hand.isNotEmpty) i,
  ];

  bool get isOver => alive.length <= 1;

  int? get winner => isOver && alive.isNotEmpty ? alive.first : null;

  Round play(int attribute) {
    final chooser = turn;
    final countsBefore = counts;
    final seats = alive;
    final played = {for (final i in seats) i: players[i].hand.removeAt(0)};
    final attr = deck.attributes[attribute];
    final values = [for (final i in seats) played[i]!.values[attribute]];
    final best = attr.higherIsBetter ? values.reduce(max) : values.reduce(min);
    final leaders = [
      for (final i in seats)
        if (played[i]!.values[attribute] == best) i,
    ];

    int? winner;
    if (leaders.length == 1) {
      winner = leaders.first;
      players[winner].hand.addAll([
        played[winner]!,
        for (final i in seats)
          if (i != winner) played[i]!,
      ]);
      for (final i in seats) {
        if (i != winner) players[i].roundsLost++;
      }
      turn = winner;
    } else {
      for (final i in seats) {
        players[i].hand.add(played[i]!);
      }
    }
    return Round(chooser: chooser, attribute: attribute, played: played, winner: winner, countsBefore: countsBefore);
  }

  void leave(int seat) {
    players[seat].hand.clear();
    if (isOver || alive.contains(turn)) return;
    turn = alive.firstWhere((i) => i > turn, orElse: () => alive.first);
  }
}

/// The computer's choice. The easiest and the hardest level look at the cards
/// of the other players and pick an attribute that loses or wins.
int pickAttribute(Game game, int seat, Difficulty level, [Random? random]) {
  final rng = random ?? Random();
  final card = game.players[seat].hand.first;
  final attributes = game.deck.attributes;
  final all = [for (var i = 0; i < attributes.length; i++) i];
  final rivals = [
    for (final i in game.alive)
      if (i != seat) game.players[i].hand.first,
  ];
  int any(Iterable<int> options) {
    final list = options.toList();
    return list.isEmpty ? rng.nextInt(all.length) : list[rng.nextInt(list.length)];
  }

  bool beats(GameCard a, GameCard b, int i) =>
      attributes[i].higherIsBetter ? a.values[i] > b.values[i] : a.values[i] < b.values[i];

  int best() {
    final strengths = [for (final i in all) game.deck.strength(i, card.values[i])];
    final top = strengths.reduce(max);
    return any(all.where((i) => strengths[i] == top));
  }

  return switch (level) {
    Difficulty.veryEasy => any(all.where((i) => rivals.any((r) => beats(r, card, i)))),
    Difficulty.easy => any(all),
    Difficulty.normal => rng.nextBool() ? best() : any(all),
    Difficulty.hard => best(),
    Difficulty.veryHard => () {
      final winning = all.where((i) => rivals.every((r) => beats(card, r, i))).toList();
      return winning.isEmpty ? best() : any(winning);
    }(),
  };
}
