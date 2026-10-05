import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'engine.dart';

enum Phase { choosing, picked, reveal, over }

/// Drives the screen through the stages of a round: an attribute is chosen,
/// shown on the player's card, and then the cards of all players are revealed.
/// Choices that arrive while a round is still on screen wait their turn.
abstract class GameSession extends ChangeNotifier {
  GameSession(this.game);

  final Game game;

  Phase phase = Phase.choosing;
  Round? round;
  int number = 1;

  final _pending = <VoidCallback>[];
  Timer? _timer;
  bool _disposed = false;

  /// The seat whose hand is shown on this screen.
  int get viewer;

  bool get canChoose => phase == Phase.choosing && game.turn == viewer && game.players[viewer].hand.isNotEmpty;

  bool get won => game.winner == viewer;
  int get points => won ? max(1, game.totalCards - game.players[viewer].roundsLost) : 0;

  void choose(int attribute);

  void receive(int seat, int attribute) => _enqueue(() {
    if (seat == game.turn && attribute >= 0 && attribute < game.deck.attributes.length && !game.isOver) {
      _play(attribute);
    }
  });

  void leave(int seat) => _enqueue(() {
    game.leave(seat);
    _afterTurnChange();
  });

  void _enqueue(VoidCallback event) {
    _pending.add(event);
    _drain();
  }

  void _drain() {
    while (phase == Phase.choosing && _pending.isNotEmpty) {
      _pending.removeAt(0)();
    }
  }

  void _play(int attribute) {
    round = game.play(attribute);
    phase = Phase.picked;
    notifyListeners();
    _timer = Timer(const Duration(milliseconds: 850), reveal);
  }

  void reveal() {
    if (phase != Phase.picked) return;
    _timer?.cancel();
    phase = Phase.reveal;
    notifyListeners();
  }

  void next() {
    if (phase != Phase.reveal) return;
    round = null;
    number++;
    _afterTurnChange();
  }

  void _afterTurnChange() {
    if (game.isOver) {
      phase = Phase.over;
      notifyListeners();
      return;
    }
    phase = Phase.choosing;
    notifyListeners();
    onTurn();
    _drain();
  }

  void onTurn() {}

  void schedule(Duration delay, VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, () {
      if (!_disposed) action();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

/// Against the computer, or taking turns on one device.
class LocalSession extends GameSession {
  LocalSession(super.game, {this.level}) {
    onTurn();
  }

  final Difficulty? level;
  bool handover = false;
  int _lastTurn = 0;

  bool get hotSeat => level == null;

  @override
  int get viewer => hotSeat ? (round?.chooser ?? game.turn) : 0;

  @override
  void choose(int attribute) {
    if (canChoose) receive(viewer, attribute);
  }

  @override
  void onTurn() {
    if (hotSeat) {
      if (game.turn != _lastTurn) handover = true;
      _lastTurn = game.turn;
    } else if (game.turn != viewer) {
      schedule(const Duration(milliseconds: 1100), () => receive(game.turn, pickAttribute(game, game.turn, level!)));
    }
  }

  void confirmHandover() {
    handover = false;
    notifyListeners();
  }
}
