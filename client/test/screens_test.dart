// Renders the screens to test/shots when SHOT_DIR is set (see support.dart).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trump_cards/cards/card_style.dart';
import 'package:trump_cards/cards/playing_card.dart';
import 'package:trump_cards/core/models.dart';
import 'package:trump_cards/core/store.dart';
import 'package:trump_cards/decks/card_editor.dart';
import 'package:trump_cards/decks/cards_screen.dart';
import 'package:trump_cards/decks/deck_editor.dart';
import 'package:trump_cards/decks/library_screen.dart';
import 'package:trump_cards/game/duo_screen.dart';
import 'package:trump_cards/game/engine.dart';
import 'package:trump_cards/game/game_screen.dart';
import 'package:trump_cards/game/online.dart';
import 'package:trump_cards/game/session.dart';
import 'package:trump_cards/home/friends_screen.dart';
import 'package:trump_cards/home/home_screen.dart';
import 'package:trump_cards/home/lobby_screen.dart';
import 'package:trump_cards/settings/about_screen.dart';
import 'package:trump_cards/settings/settings_screen.dart';
import 'package:trump_cards/settings/stats_screen.dart';

import 'support.dart';

final _scenarios = <String, Future<void> Function(WidgetTester)>{};

void scenario(String name, Future<void> Function(WidgetTester) body) => _scenarios[name] = body;

void main() {
  late Settings settings;
  late Library library;

  setUpAll(loadFonts);

  Future<void> show(
    WidgetTester t,
    Widget home,
    String name, {
    bool dark = false,
    Size size = const Size(390, 844),
    String locale = 'en',
  }) async {
    await pumpApp(t, home, settings: settings, library: library, dark: dark, size: size, locale: locale);
    await settle(t);
    await shot(t, name);
  }

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    scenario('home $mode', (t) => show(t, const HomeScreen(), 'home_$mode', dark: dark));

    scenario('game $mode', (t) async {
      final game = Game.deal(library.deck, [Player('Yannick'), Player('Computer', bot: true)], 8);
      final session = LocalSession(game, level: Difficulty.normal);
      await pumpApp(
        t,
        GameScreen(session: session),
        settings: settings,
        library: library,
        dark: dark,
      );
      await settle(t);
      await shot(t, 'game_choose_$mode');
      session.choose(1);
      await t.pump(const Duration(milliseconds: 1100));
      await t.pump(const Duration(milliseconds: 1500));
      await settle(t);
      await shot(t, 'game_reveal_$mode');
    });
  }

  scenario('sheet', (t) async {
    await pumpApp(t, const HomeScreen(), settings: settings, library: library);
    await t.tap(find.byIcon(Icons.person_rounded));
    await settle(t);
    await shot(t, 'sheet_single');
  });

  scenario('sheet duo', (t) async {
    await pumpApp(t, const FriendsScreen(), settings: settings, library: library);
    await t.tap(find.byIcon(Icons.phone_android_rounded));
    await settle(t);
    await shot(t, 'sheet_duo');
  });

  scenario('four players', (t) async {
    final game = Game.deal(library.deck, [Player('Anna'), Player('Ben'), Player('Cleo'), Player('Dev')], 6);
    final session = LocalSession(game);
    await pumpApp(
      t,
      GameScreen(session: session, ranked: false),
      settings: settings,
      library: library,
    );
    await settle(t);
    session.choose(0);
    await t.pump(const Duration(milliseconds: 1100));
    await t.pump(const Duration(milliseconds: 2500));
    await settle(t);
    await shot(t, 'game_four');
  });

  scenario('wide', (t) async {
    final game = Game.deal(library.deck, [Player('Yannick'), Player('Computer', bot: true)], 8);
    final session = LocalSession(game, level: Difficulty.hard);
    await show(t, GameScreen(session: session), 'game_wide', size: const Size(1280, 800), dark: true);
    session.choose(2);
    await t.pump(const Duration(milliseconds: 1100));
    await t.pump(const Duration(milliseconds: 2500));
    await settle(t);
    await shot(t, 'game_wide_reveal');
  });

  scenario('result', (t) async {
    final game = Game.deal(library.deck, [Player('Yannick'), Player('Computer', bot: true)], 8);
    final top = game.players[0].hand.first;
    game.players[1].hand
      ..clear()
      ..add(top.copyWith(values: [for (final _ in top.values) 0.0]));
    final session = LocalSession(game, level: Difficulty.hard);
    await pumpApp(
      t,
      GameScreen(session: session),
      settings: settings,
      library: library,
    );
    await settle(t);
    session.choose(0);
    await t.pump(const Duration(milliseconds: 1100));
    await t.pump(const Duration(milliseconds: 1500));
    session.next();
    await settle(t);
    await shot(t, 'game_result');
  });

  Future<void> designs(WidgetTester t, Deck deck, String name, {bool dark = false}) async {
    final card = deck.cards.first;
    await settings.setHints(true);
    await pumpApp(
      t,
      Scaffold(
        body: GridView.count(
          crossAxisCount: 5,
          childAspectRatio: cardAspect * 0.92,
          padding: const EdgeInsets.all(12),
          mainAxisSpacing: 4,
          crossAxisSpacing: 12,
          children: [
            for (var i = 0; i < CardStyle.ids.length; i++)
              Column(
                children: [
                  Expanded(
                    child: PlayingCard(
                      card: card,
                      deck: deck,
                      style: CardStyle.of(i, dark ? Brightness.dark : Brightness.light),
                      selected: i == 1 ? 1 : null,
                      selectedColor: const Color(0xFF17A65A),
                    ),
                  ),
                  Text(CardStyle.ids[i]),
                ],
              ),
          ],
        ),
      ),
      settings: settings,
      library: library,
      size: const Size(1400, 1900),
      dark: dark,
    );
    await settle(t);
    await shot(t, name);
  }

  scenario('designs', (t) => designs(t, library.deck, 'designs'));
  scenario('designs dark', (t) => designs(t, library.deck, 'designs_dark', dark: true));
  scenario('designs six', (t) {
    final deck = library.deck;
    final six = deck.copyWith(
      attributes: [
        ...deck.attributes,
        const Attribute(label: 'Seats', measure: 'count', higherIsBetter: true),
      ],
      cards: [
        for (final c in deck.cards) c.copyWith(values: [...c.values, 4]),
      ],
    );
    return designs(t, six, 'designs_six');
  });

  scenario('motion', (t) async {
    final game = Game.deal(library.deck, [Player('Yannick'), Player('Computer', bot: true)], 8);
    final session = LocalSession(game, level: Difficulty.normal);
    await pumpApp(
      t,
      GameScreen(session: session),
      settings: settings,
      library: library,
    );
    await settle(t);
    session.choose(1);
    await t.pump(const Duration(milliseconds: 300));
    await shot(t, 'motion_0_picked');
    await t.pump(const Duration(milliseconds: 600));
    for (final ms in [150, 300, 450, 700]) {
      await t.pump(const Duration(milliseconds: 150));
      await shot(t, 'motion_1_reveal_$ms');
    }
    await settle(t);
    session.next();
    for (final ms in [100, 250, 400, 700]) {
      await t.pump(const Duration(milliseconds: 150));
      await shot(t, 'motion_2_next_$ms');
    }
    await settle(t, 3000);
  });

  scenario('info', (t) async {
    await pumpApp(
      t,
      Center(
        child: SizedBox(
          width: 340,
          child: PlayingCard(card: library.deck.cards.first, deck: library.deck),
        ),
      ),
      settings: settings,
      library: library,
    );
    await t.tap(find.byIcon(Icons.info_outline_rounded));
    await settle(t);
    await shot(t, 'info');
  });

  scenario('notch', (t) async {
    t.view.padding = const FakeViewPadding(top: 94, bottom: 68);
    await show(t, const HomeScreen(), 'home_notch');
    t.view.resetPadding();
  });

  scenario('ipad', (t) async {
    const size = Size(1024, 1366);
    await show(t, const HomeScreen(), 'ipad_home', size: size, dark: true);
    final game = Game.deal(library.deck, [Player('Player'), Player('Computer', bot: true)], 8);
    final session = LocalSession(game, level: Difficulty.normal);
    await show(t, GameScreen(session: session), 'ipad_game', size: size, dark: true);
    session.choose(1);
    await t.pump(const Duration(milliseconds: 900));
    await settle(t, 2500);
    await shot(t, 'ipad_reveal');
  });

  scenario('wide home', (t) => show(t, const HomeScreen(), 'home_wide', size: const Size(1280, 800)));
  scenario('about', (t) => show(t, const AboutScreen(), 'about', size: const Size(390, 1900)));
  scenario('duo', (t) async {
    final game = DuoGame(library.deck, 8, youBegin: true);
    await show(t, DuoScreen(game: game), 'duo');
    game.choose(1);
    await settle(t);
    await shot(t, 'duo_judge');
  });

  scenario('ru', (t) async {
    final game = Game.deal(library.deck, [Player('Яна'), Player('Компьютер', bot: true)], 8);
    await show(
      t,
      GameScreen(session: LocalSession(game, level: Difficulty.normal)),
      'game_ru',
      locale: 'ru',
    );
    await show(t, const FriendsScreen(), 'friends_ru', locale: 'ru');
    await show(t, const SettingsScreen(), 'settings_ru', locale: 'ru', size: const Size(390, 1500));
  });

  scenario('friends', (t) => show(t, const FriendsScreen(), 'friends'));
  scenario('library', (t) => show(t, const LibraryScreen(), 'library'));
  scenario('cards', (t) => show(t, const CardsScreen(), 'cards'));
  scenario('viewer', (t) => show(t, CardViewer(sort: byName, cardId: library.deck.cards.first.id), 'viewer'));
  scenario('card editor', (t) => show(t, const CardEditorScreen(), 'card_editor', size: const Size(390, 1400)));
  scenario('deck editor', (t) => show(t, const DeckEditorScreen(), 'deck_editor', size: const Size(390, 1100)));
  scenario('settings', (t) => show(t, const SettingsScreen(), 'settings', size: const Size(390, 1500)));
  scenario('stats', (t) => show(t, const StatsScreen(), 'stats'));

  scenario('lobby', (t) async {
    final client = OnlineClient('Yannick')
      ..state = OnlineState.lobby
      ..code = '4821'
      ..players = ['Yannick', 'Alex']
      ..info = {'deck': 'Cars'};
    await show(t, LobbyScreen(client: client, cards: 8), 'lobby');
  });

  testWidgets('every screen renders', (tester) async {
    final only = Platform.environment['ONLY'];
    for (final entry in _scenarios.entries.where((e) => only == null || e.key == only)) {
      (settings, library) = await setUpStore({'wonGames': 7, 'lostGames': 5, 'points': 61, 'highscore': 14});
      await tester.pumpWidget(const SizedBox());
      await entry.value(tester);
    }
  });
}
