// Plays a complete game between two clients against a running server:
//   python server/server.py --port 8765
//   flutter test test/online_test.dart --dart-define=WS_URL=ws://127.0.0.1:8765
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trump_cards/core/config.dart';
import 'package:trump_cards/game/online.dart';
import 'package:trump_cards/game/session.dart';

import 'support.dart';

Future<void> until(bool Function() condition, String what) async {
  for (var i = 0; i < 100 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  expect(condition(), isTrue, reason: what);
}

void main() {
  final enabled = serverUrl.startsWith('ws://');

  test('two players play a game to the end', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final (_, library) = await setUpStore();

    final host = OnlineClient('Alice');
    final guest = OnlineClient('Bob');
    addTearDown(host.dispose);
    addTearDown(guest.dispose);

    await host.create({'deck': 'Cars', 'cards': 6});
    await until(() => host.code.isNotEmpty, 'host has a code');
    await guest.join(host.code);
    await until(() => host.players.length == 2 && guest.players.length == 2, 'both are in the lobby');
    expect(guest.me, 1);

    await startOnlineGame(host, library.deck, 6);
    await until(() => host.state == OnlineState.playing && guest.state == OnlineState.playing, 'game started');

    final games = [OnlineGame.fromStart(host), OnlineGame.fromStart(guest)];
    expect(games[0].game.counts, games[1].game.counts);
    expect(games[0].game.turn, games[1].game.turn);

    guest.dropConnection();
    await until(() => guest.reconnecting, 'the guest notices the lost connection');
    await until(() => !guest.reconnecting, 'the guest is back');

    for (var round = 0; round < 400 && games[0].phase != Phase.over; round++) {
      final chooser = games.firstWhere((g) => g.canChoose);
      chooser.choose(round % chooser.game.deck.attributes.length);
      await until(() => games.every((g) => g.phase == Phase.picked), 'both see the pick');
      for (final g in games) {
        g.reveal();
        g.next();
      }
      expect(games[0].game.counts, games[1].game.counts);
    }

    expect(games[0].phase, Phase.over);
    expect(games[1].phase, Phase.over);
    expect(games[0].game.winner, games[1].game.winner);
    expect(games[0].won != games[1].won, isTrue);
  }, skip: enabled ? false : 'start the server and pass --dart-define=WS_URL=ws://127.0.0.1:8765');
}
