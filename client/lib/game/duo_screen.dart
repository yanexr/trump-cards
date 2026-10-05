import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../cards/playing_card.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../theme.dart';
import '../ui.dart';
import 'game_screen.dart';

/// Two players, each with a phone and the same deck. Nobody gets the cards of
/// the other: whoever loses a round drops the card. The game ends when one of
/// them has only [remaining] cards left, so the last cards decide nothing.
class DuoGame extends ChangeNotifier {
  DuoGame(this.deck, this.cards, {required this.youBegin})
    : hand = ([...deck.cards]..shuffle()).take(cards).toList(),
      opponent = cards,
      myTurn = youBegin;

  static const remaining = 3;

  final Deck deck;
  final int cards;
  final bool youBegin;
  final List<GameCard> hand;
  int opponent;
  bool myTurn;
  int? attribute;
  bool? lastWon;
  int lost = 0;

  bool get over => hand.length <= remaining || opponent <= remaining;
  bool get won => opponent <= remaining;
  int get points => won ? max(1, 2 * cards - lost) : 0;
  bool get canJudge => !myTurn || attribute != null;

  void choose(int index) {
    attribute = attribute == index && !myTurn ? null : index;
    notifyListeners();
  }

  void judge(bool win) {
    final card = hand.removeAt(0);
    if (win) {
      hand.add(card);
      opponent--;
    } else {
      lost++;
    }
    myTurn = win;
    lastWon = win;
    attribute = null;
    notifyListeners();
  }
}

class DuoScreen extends StatefulWidget {
  const DuoScreen({super.key, required this.game});

  final DuoGame game;

  @override
  State<DuoScreen> createState() => _DuoScreenState();
}

class _DuoScreenState extends State<DuoScreen> {
  late DuoGame _game = widget.game;
  bool _recorded = false;
  bool _newBest = false;

  void _judge(bool win) {
    HapticFeedback.mediumImpact();
    _game.judge(win);
    if (_game.over && !_recorded) {
      _recorded = true;
      final settings = context.read<Settings>();
      _newBest = _game.points > settings.highscore;
      settings.recordGame(won: _game.won, points: _game.points);
    }
  }

  Future<void> _exit() async {
    if (_game.over || await confirmExit(context)) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _again() => setState(() {
    _game = DuoGame(_game.deck, _game.cards, youBegin: _game.youBegin);
    _recorded = false;
    _newBest = false;
  });

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _exit();
    },
    child: Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _game,
          builder: (context, _) {
            final game = _game;
            if (game.over) {
              return ResultView(
                won: game.won,
                title: game.won ? 'game.youWon'.tr() : 'game.youLost'.tr(),
                points: game.won ? game.points : null,
                newBest: _newBest,
                onPlayAgain: _again,
                onExit: _exit,
              );
            }
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      GameHeader(title: deckText(game.deck.name), subtitle: 'duo.title'.tr(), onExit: _exit),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: PlayerBadge(
                              name: playerName(context.watch<Settings>()),
                              count: game.hand.length,
                              active: game.myTurn,
                              you: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: PlayerBadge(name: 'duo.opponent'.tr(), count: game.opponent, active: !game.myTurn),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(child: _Pile(game: game)),
                      const SizedBox(height: 12),
                      _Actions(game: game, onJudge: _judge),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _Pile extends StatelessWidget {
  const _Pile({required this.game});

  final DuoGame game;

  @override
  Widget build(BuildContext context) {
    final card = game.hand.first;
    final key = ValueKey(card.id);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 520),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final incoming = child.key == key;
        final away = game.lastWon == true ? const Offset(-0.6, -1.2) : const Offset(0.6, -1.2);
        return SlideTransition(
          position: Tween(begin: incoming ? const Offset(0, 0.5) : away, end: Offset.zero).animate(animation),
          child: ScaleTransition(
            scale: Tween(begin: incoming ? 0.85 : 0.25, end: 1.0).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          ),
        );
      },
      child: Center(
        key: key,
        child: PlayingCard(
          card: card,
          deck: game.deck,
          selected: game.attribute,
          selectedColor: blue,
          onSelect: (i) {
            HapticFeedback.selectionClick();
            game.choose(i);
          },
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.game, required this.onJudge});

  final DuoGame game;
  final ValueChanged<bool> onJudge;

  @override
  Widget build(BuildContext context) {
    final hint = game.myTurn ? (game.attribute == null ? 'duo.pick'.tr() : 'duo.compare'.tr()) : 'duo.listen'.tr();
    Widget button(bool win) => Expanded(
      child: FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: win ? winColor : loseColor, minimumSize: const Size(0, 64)),
        onPressed: game.canJudge ? () => onJudge(win) : null,
        icon: Icon(win ? Icons.check_rounded : Icons.close_rounded, size: 26),
        label: Text(win ? 'duo.won'.tr() : 'duo.lost'.tr()),
      ),
    );
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            hint,
            key: ValueKey(hint),
            textAlign: TextAlign.center,
            style: context.text.titleSmall?.copyWith(color: game.myTurn ? blue : context.colors.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 250),
          opacity: game.canJudge ? 1 : 0.4,
          child: Row(children: [button(true), const SizedBox(width: 12), button(false)]),
        ),
      ],
    );
  }
}
