import 'dart:async';
import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../cards/playing_card.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../theme.dart';
import '../ui.dart';
import 'engine.dart';
import 'online.dart';
import 'session.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.session, this.onPlayAgain, this.ranked = true});

  final GameSession session;
  final VoidCallback? onPlayAgain;
  final bool ranked;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _recorded = false;
  bool _newBest = false;
  late final List<GlobalKey> _chips = [for (final _ in session.game.players) GlobalKey()];

  GameSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    session.addListener(_onChange);
  }

  void _onChange() {
    if (session.phase != Phase.over || _recorded) return;
    _recorded = true;
    HapticFeedback.mediumImpact();
    if (!widget.ranked) return;
    final settings = context.read<Settings>();
    _newBest = session.points > settings.highscore;
    settings.recordGame(won: session.won, points: session.points);
  }

  @override
  void dispose() {
    session.removeListener(_onChange);
    session.dispose();
    super.dispose();
  }

  Future<void> _exit() async {
    if (session.phase == Phase.over || await confirmExit(context)) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _key(int? attribute) {
    if (attribute != null && attribute < session.game.deck.attributes.length && session.canChoose) {
      session.choose(attribute);
    } else if (attribute == null) {
      session.next();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _exit();
    },
    child: CallbackShortcuts(
      bindings: {
        for (var i = 1; i <= 9; i++) SingleActivator(LogicalKeyboardKey(0x30 + i)): () => _key(i - 1),
        const SingleActivator(LogicalKeyboardKey.enter): () => _key(null),
        const SingleActivator(LogicalKeyboardKey.space): () => _key(null),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: Listenable.merge([session, if (session is OnlineGame) (session as OnlineGame).client]),
              builder: (context, _) {
                final s = session;
                if (s is LocalSession && s.handover) {
                  return _Handover(name: s.game.players[s.game.turn].name, onReady: s.confirmHandover);
                }
                return Stack(
                  children: [
                    _Layout(session: s, chips: _chips, onExit: _exit),
                    if (s is OnlineGame && s.client.reconnecting) const _Reconnecting(),
                    if (s is OnlineGame && s.client.state == OnlineState.failed)
                      Positioned.fill(
                        child: _Notice(icon: Icons.cloud_off_rounded, message: s.client.error ?? '', onExit: _exit),
                      ),
                    if (s.phase == Phase.over)
                      Positioned.fill(
                        child: _Result(
                          session: s,
                          newBest: _newBest,
                          ranked: widget.ranked,
                          onPlayAgain: widget.onPlayAgain,
                          onExit: _exit,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

Future<bool> confirmExit(BuildContext context) => confirm(
  context,
  title: 'game.exitTitle'.tr(),
  message: 'game.exitMessage'.tr(),
  action: 'game.exit'.tr(),
  icon: Icons.logout_rounded,
  destructive: true,
);

class _Layout extends StatelessWidget {
  const _Layout({required this.session, required this.chips, required this.onExit});

  final GameSession session;
  final List<GlobalKey> chips;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 820 && size.maxWidth > size.maxHeight * 1.15;
      final header = GameHeader(
        title: deckText(session.game.deck.name),
        subtitle: 'game.round'.tr(args: ['${session.number}']),
        onExit: onExit,
      );
      final table = _Table(session: session, chips: chips);
      final status = _StatusBar(session: session);
      if (wide) {
        return Row(
          children: [
            Expanded(
              child: Padding(padding: const EdgeInsets.fromLTRB(24, 16, 8, 16), child: table),
            ),
            Container(
              width: 360,
              margin: const EdgeInsets.fromLTRB(8, 16, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(32),
              ),
              child: Column(
                children: [
                  header,
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      child: _Players(session: session, chips: chips, vertical: true),
                    ),
                  ),
                  const SizedBox(height: 12),
                  status,
                ],
              ),
            ),
          ],
        );
      }
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 0), child: header),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _Players(session: session, chips: chips, vertical: false),
              ),
              Expanded(
                child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: table),
              ),
              Align(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: status),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class GameHeader extends StatelessWidget {
  const GameHeader({super.key, required this.title, required this.subtitle, required this.onExit});

  final String title;
  final String subtitle;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filledTonal(
        tooltip: 'game.exit'.tr(),
        onPressed: onExit,
        style: IconButton.styleFrom(backgroundColor: context.colors.surfaceContainer),
        icon: const Icon(Icons.close_rounded),
      ),
      Expanded(
        child: Column(
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleMedium),
            Text(subtitle, style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant)),
          ],
        ),
      ),
      const SizedBox(width: 48),
    ],
  );
}

class _Players extends StatelessWidget {
  const _Players({required this.session, required this.chips, required this.vertical});

  final GameSession session;
  final List<GlobalKey> chips;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final game = session.game;
    final round = session.round;
    final counts = round != null && session.phase != Phase.choosing ? round.countsBefore : game.counts;
    final turn = round?.chooser ?? game.turn;
    final badges = [
      for (var i = 0; i < game.players.length; i++)
        PlayerBadge(
          key: chips[i],
          name: game.players[i].name,
          bot: game.players[i].bot,
          count: counts[i],
          active: i == turn && !game.isOver,
          you: i == session.viewer && !(session is LocalSession && (session as LocalSession).hotSeat),
          compact: !vertical && game.players.length > 2,
        ),
    ];
    if (vertical) {
      return Column(
        children: [for (final b in badges) Padding(padding: const EdgeInsets.only(bottom: 10), child: b)],
      );
    }
    return Row(
      children: [
        for (final (i, b) in badges.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: b)],
      ],
    );
  }
}

/// A player with the number of cards in their pile.
class PlayerBadge extends StatelessWidget {
  const PlayerBadge({
    super.key,
    required this.name,
    required this.count,
    required this.active,
    this.bot = false,
    this.you = false,
    this.compact = false,
  });

  final String name;
  final int count;
  final bool active;
  final bool bot;
  final bool you;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final out = count == 0;
    final fg = active ? Colors.white : colors.onSurface;
    Widget tally(Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.style_rounded, size: 14, color: color.withValues(alpha: 0.8)),
        const SizedBox(width: 3),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
          child: Text(
            '$count',
            key: ValueKey(count),
            style: context.text.labelLarge?.copyWith(color: color),
          ),
        ),
      ],
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(compact ? 6 : 8),
      decoration: ShapeDecoration(
        color: active ? blue : colors.surfaceContainerLow,
        shape: const StadiumBorder(),
        shadows: active
            ? [BoxShadow(color: blue.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))]
            : null,
      ),
      child: Opacity(
        opacity: out ? 0.45 : 1,
        child: Row(
          children: [
            CircleAvatar(
              radius: compact ? 15 : 18,
              backgroundColor: active ? Colors.white.withValues(alpha: 0.22) : colors.surfaceContainer,
              foregroundColor: fg,
              child: bot
                  ? Icon(Icons.smart_toy_rounded, size: compact ? 17 : 20)
                  : Text(
                      name.characters.firstOrNull?.toUpperCase() ?? '?',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: compact ? 14 : 16),
                    ),
            ),
            SizedBox(width: compact ? 6 : 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelLarge?.copyWith(color: fg),
                  ),
                  if (compact)
                    tally(fg)
                  else if (you)
                    Text('lobby.you'.tr(), style: context.text.labelSmall?.copyWith(color: fg.withValues(alpha: 0.75))),
                ],
              ),
            ),
            if (!compact)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: ShapeDecoration(
                  color: active ? Colors.white : colors.surfaceContainer,
                  shape: const StadiumBorder(),
                ),
                child: tally(active ? blue : colors.onSurface),
              ),
          ],
        ),
      ),
    );
  }
}

/// Where a card is on the table: its rectangle, rotation, how far it is turned
/// face down and how visible it is.
class _Place {
  const _Place(this.rect, {this.angle = 0, this.turn = 0, this.opacity = 1});

  final Rect rect;
  final double angle;
  final double turn;
  final double opacity;

  static _Place lerp(_Place a, _Place b, double t) => _Place(
    Rect.lerp(a.rect, b.rect, t)!,
    angle: lerpDouble(a.angle, b.angle, t)!,
    turn: lerpDouble(a.turn, b.turn, t)!,
    opacity: lerpDouble(a.opacity, b.opacity, t * t * t)!.clamp(0, 1),
  );
}

class _Shown {
  _Shown(this.card, this.from, this.to, {this.attribute, this.color, this.curve = Curves.easeOutCubic});

  final GameCard card;
  final _Place from;
  final _Place to;
  final int? attribute;
  final Color? color;
  final Curve curve;
  bool leaving = false;

  _Place at(double t) => _Place.lerp(from, to, curve.transform(t));
}

/// The cards on the table. Every card keeps its place between rounds and moves
/// to the next one: from the player's pile into the hand, up into the duel and
/// finally onto the pile of the round's winner.
const maxCardHeight = 760.0;

class _Table extends StatefulWidget {
  const _Table({required this.session, required this.chips});

  final GameSession session;
  final List<GlobalKey> chips;

  @override
  State<_Table> createState() => _TableState();
}

class _TableState extends State<_Table> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _cards.removeWhere((_, c) => c.leaving));
    });
  final _cards = <int, _Shown>{};
  Size _size = Size.zero;
  Round? _lastRound;
  (Phase, int, int)? _stage;

  GameSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    session.addListener(_onSession);
  }

  @override
  void dispose() {
    session.removeListener(_onSession);
    _motion.dispose();
    super.dispose();
  }

  void _onSession() {
    if ((session.phase, session.number, session.viewer) != _stage) _relayout();
  }

  Rect get _hand {
    final height = min(maxCardHeight, min(_size.height, _size.width / cardAspect));
    return Rect.fromCenter(center: _size.center(Offset.zero), width: height * cardAspect, height: height);
  }

  List<Rect> _slots(int count) {
    const gap = 16.0;
    final portrait = _size.width < _size.height * 0.9;
    final (cols, rows) = count <= 2 ? (portrait ? (1, count) : (count, 1)) : (2, 2);
    final cellW = (_size.width - gap * (cols - 1)) / cols;
    final cellH = (_size.height - gap * (rows - 1)) / rows;
    final height = min(maxCardHeight * (count <= 2 ? 0.72 : 0.6), min(cellH, cellW / cardAspect));
    final width = height * cardAspect;
    final gridW = cols * width + (cols - 1) * gap;
    final gridH = rows * height + (rows - 1) * gap;
    final origin = Offset((_size.width - gridW) / 2, (_size.height - gridH) / 2);
    return [
      for (var i = 0; i < count; i++)
        Rect.fromLTWH(origin.dx + (i % cols) * (width + gap), origin.dy + (i ~/ cols) * (height + gap), width, height),
    ];
  }

  Rect _pile(int seat) {
    final table = context.findRenderObject() as RenderBox?;
    final chip = widget.chips[seat].currentContext?.findRenderObject() as RenderBox?;
    var center = Offset(_size.width / 2, -40);
    if (table != null && chip != null && chip.attached) {
      center = chip.localToGlobal(chip.size.center(Offset.zero)) - table.localToGlobal(Offset.zero);
    }
    return Rect.fromCenter(center: center, width: 40, height: 40 / cardAspect);
  }

  void _relayout({bool snap = false}) {
    if (_size.isEmpty || !mounted) return;
    final game = session.game;
    final round = session.round;
    final current = {for (final e in _cards.entries) e.key: e.value.at(_motion.value)};
    final next = <int, _Shown>{};
    var duration = const Duration(milliseconds: 800);

    if (round != null && session.phase == Phase.reveal) {
      _lastRound = round;
      final seats = round.played.keys.toList()
        ..sort((a, b) => a == session.viewer ? -1 : (b == session.viewer ? 1 : a - b));
      final slots = _slots(seats.length);
      var delay = 0;
      for (final (i, seat) in seats.indexed) {
        final card = round.played[seat]!;
        final mine = seat == session.viewer;
        final start = mine ? 0.0 : min(0.5, 0.12 + 0.18 * delay++);
        next[card.id] = _Shown(
          card,
          current[card.id] ?? _Place(slots[i].translate(_size.width, 0), angle: 0.3, turn: 1),
          _Place(slots[i]),
          attribute: round.attribute,
          color: round.isDraw ? drawColor : (round.winner == seat ? winColor : loseColor),
          curve: Interval(start, min(1, start + 0.62), curve: Curves.easeOutCubic),
        );
      }
      duration = Duration(milliseconds: 850 + 150 * max(0, seats.length - 2));
      Future.delayed(duration * 0.75, () {
        if (mounted) HapticFeedback.lightImpact();
      });
    } else {
      final mine = round?.played[session.viewer] ?? game.players[session.viewer].hand.firstOrNull;
      if (mine != null && session.phase != Phase.over) {
        final pile = _pile(session.viewer);
        next[mine.id] = _Shown(
          mine,
          current[mine.id] ?? _Place(pile, angle: -0.2, opacity: 0.6),
          _Place(_hand),
          curve: current.containsKey(mine.id) ? Curves.easeOutCubic : const Interval(0.4, 1, curve: Curves.easeOutBack),
        );
      }
      for (final e in _cards.entries.where((e) => !next.containsKey(e.key))) {
        final seat = _lastRound?.winner ?? _seatOf(e.key);
        next[e.key] = _Shown(
          e.value.card,
          current[e.key]!,
          _Place(_pile(seat), opacity: 0, angle: 0.15),
          attribute: e.value.attribute,
          color: e.value.color,
          curve: const Interval(0, 0.55, curve: Curves.easeInOutCubic),
        )..leaving = true;
      }
    }

    _stage = (session.phase, session.number, session.viewer);
    setState(() {
      _cards
        ..clear()
        ..addAll(next);
    });
    if (snap) {
      _motion.value = 1;
      _cards.updateAll(
        (_, c) => _Shown(c.card, c.to, c.to, attribute: c.attribute, color: c.color)..leaving = c.leaving,
      );
    } else {
      _motion
        ..duration = duration
        ..forward(from: 0);
    }
  }

  int _seatOf(int cardId) {
    final played = _lastRound?.played.entries.where((e) => e.value.id == cardId).firstOrNull;
    return played?.key ?? session.viewer;
  }

  Widget _face(_Shown shown, _Place place) {
    final game = session.game;
    final round = session.round;
    final front = AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      child: shown.attribute != null
          ? GestureDetector(
              key: const ValueKey('duel'),
              onTap: () => _showCard(shown.card),
              child: DuelFace(card: shown.card, deck: game.deck, attribute: shown.attribute!, color: shown.color),
            )
          : PlayingCard(
              key: const ValueKey('full'),
              card: shown.card,
              deck: game.deck,
              selected: round?.attribute,
              selectedColor: blue,
              onSelect: session.canChoose && !shown.leaving
                  ? (i) {
                      HapticFeedback.selectionClick();
                      session.choose(i);
                    }
                  : null,
            ),
    );
    return turned(place.turn, front, const CardBack());
  }

  void _showCard(GameCard card) => showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: PlayingCard(card: card, deck: session.game.deck),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      if (size != _size) {
        final first = _size.isEmpty;
        _size = size;
        WidgetsBinding.instance.addPostFrameCallback((_) => _relayout(snap: !first));
      }
      final spectating = session.game.players[session.viewer].hand.isEmpty;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          if (spectating && _cards.isEmpty) const _Spectating(),
          AnimatedBuilder(
            animation: _motion,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (final shown in _cards.values)
                  Builder(
                    key: ValueKey(shown.card.id),
                    builder: (context) {
                      final place = shown.at(_motion.value);
                      return Positioned.fromRect(
                        rect: place.rect,
                        child: IgnorePointer(
                          ignoring: place.opacity < 0.9,
                          child: Opacity(
                            opacity: place.opacity,
                            child: Transform.rotate(angle: place.angle, child: _face(shown, place)),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _Spectating extends StatelessWidget {
  const _Spectating();

  @override
  Widget build(BuildContext context) => EmptyState(icon: Icons.visibility_rounded, text: 'game.out'.tr());
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.session});

  final GameSession session;

  @override
  Widget build(BuildContext context) {
    final game = session.game;
    final round = session.round;
    final colors = context.colors;
    final hotSeat = session is LocalSession && (session as LocalSession).hotSeat;

    if (session.phase == Phase.reveal && round != null) {
      final (text, color, icon) = switch (round.winner) {
        null => ('game.draw'.tr(), drawColor, Icons.handshake_rounded),
        final w when w == session.viewer && !hotSeat => ('game.roundWon'.tr(), winColor, Icons.emoji_events_rounded),
        final w => (
          'game.roundWonBy'.tr(args: [game.players[w].name]),
          hotSeat ? blue : loseColor,
          hotSeat ? Icons.emoji_events_rounded : Icons.close_rounded,
        ),
      };
      return _Delayed(
        key: ValueKey(session.number),
        delay: Duration(milliseconds: 700 + 150 * max(0, round.played.length - 2)),
        child: Material(
          color: color,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: session.next,
            child: SizedBox(
              height: 68,
              child: Row(
                children: [
                  const SizedBox(width: 22),
                  Icon(icon, color: Colors.white, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    height: 52,
                    decoration: const ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
                    child: Row(
                      children: [
                        Text('game.next'.tr(), style: context.text.labelLarge?.copyWith(color: color)),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded, color: color, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final (text, waiting) = switch (session.phase) {
      Phase.choosing when session.canChoose => ('game.yourTurn'.tr(), false),
      Phase.choosing => ('game.waitingFor'.tr(args: [game.players[game.turn].name]), true),
      Phase.picked => (
        'game.picked'.tr(
          args: [game.players[round!.chooser].name, labelText(game.deck.attributes[round.attribute].label)],
        ),
        false,
      ),
      _ => ('', false),
    };
    final mine = session.canChoose;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: ShapeDecoration(
        color: mine ? blue.withValues(alpha: context.dark ? 0.25 : 0.12) : colors.surfaceContainerLow,
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [
          if (waiting)
            const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))
          else
            Icon(mine ? Icons.touch_app_rounded : Icons.bolt_rounded, color: mine ? blue : colors.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              layoutBuilder: (current, previous) =>
                  Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
              child: Text(
                text,
                key: ValueKey(text),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall?.copyWith(color: mine ? blue : colors.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Delayed extends StatefulWidget {
  const _Delayed({super.key, required this.delay, required this.child});

  final Duration delay;
  final Widget child;

  @override
  State<_Delayed> createState() => _DelayedState();
}

class _DelayedState extends State<_Delayed> {
  bool _ready = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSlide(
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOutBack,
    offset: _ready ? Offset.zero : const Offset(0, 0.4),
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: _ready ? 1 : 0,
      child: IgnorePointer(ignoring: !_ready, child: widget.child),
    ),
  );
}

class _Handover extends StatelessWidget {
  const _Handover({required this.name, required this.onReady});

  final String name;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              child: IconBadge(icon: Icons.swap_horiz_rounded, color: green, size: 96),
            ),
            const SizedBox(height: 24),
            Text(
              'game.handover'.tr(args: [name]),
              style: context.text.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'game.handoverHint'.tr(),
              style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            BigButton(
              label: 'game.handoverReady'.tr(args: [name]),
              color: green,
              icon: Icons.visibility_rounded,
              onPressed: onReady,
            ),
          ],
        ),
      ),
    ),
  );
}

class _Result extends StatelessWidget {
  const _Result({
    required this.session,
    required this.newBest,
    required this.ranked,
    required this.onPlayAgain,
    required this.onExit,
  });

  final GameSession session;
  final bool newBest;
  final bool ranked;
  final VoidCallback? onPlayAgain;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final game = session.game;
    final winner = game.winner;
    final won = !ranked || session.won;
    final title = !ranked
        ? 'game.winnerIs'.tr(args: [winner == null ? '' : game.players[winner].name])
        : won
        ? 'game.youWon'.tr()
        : 'game.youLost'.tr();
    return ResultView(
      won: won,
      title: title,
      points: ranked && won ? session.points : null,
      newBest: newBest,
      onPlayAgain: onPlayAgain,
      onExit: onExit,
    );
  }
}

/// The end of a game: trophy or not, points and what to do next.
class ResultView extends StatelessWidget {
  const ResultView({
    super.key,
    required this.won,
    required this.title,
    required this.onExit,
    this.points,
    this.newBest = false,
    this.onPlayAgain,
  });

  final bool won;
  final String title;
  final int? points;
  final bool newBest;
  final VoidCallback? onPlayAgain;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final color = won ? gold : context.colors.onSurfaceVariant;
    return ColoredBox(
      color: context.colors.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.elasticOut,
                  builder: (context, t, child) => Transform.scale(scale: 0.4 + 0.6 * t, child: child),
                  child: Align(
                    child: Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: won
                            ? const LinearGradient(
                                colors: [Color(0xFFFFD45C), gold],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: won ? null : context.colors.surfaceContainer,
                        boxShadow: won ? [BoxShadow(color: gold.withValues(alpha: 0.45), blurRadius: 40)] : null,
                      ),
                      child: Icon(
                        won ? Icons.emoji_events_rounded : Icons.sentiment_dissatisfied_rounded,
                        size: 80,
                        color: won ? Colors.white : color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(title, textAlign: TextAlign.center, style: context.text.displaySmall),
                if (points != null) ...[
                  const SizedBox(height: 16),
                  Align(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: ShapeDecoration(color: gold.withValues(alpha: 0.16), shape: const StadiumBorder()),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, color: gold),
                          const SizedBox(width: 8),
                          Text('game.points'.tr(args: ['$points']), style: context.text.titleLarge),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    newBest ? 'game.newBest'.tr() : 'game.best'.tr(args: ['${context.watch<Settings>().highscore}']),
                    textAlign: TextAlign.center,
                    style: context.text.bodyLarge?.copyWith(
                      color: newBest ? drawColor : context.colors.onSurfaceVariant,
                      fontWeight: newBest ? FontWeight.w900 : null,
                    ),
                  ),
                ],
                const SizedBox(height: 40),
                if (onPlayAgain != null) ...[
                  BigButton(
                    label: 'game.playAgain'.tr(),
                    color: blue,
                    icon: Icons.replay_rounded,
                    onPressed: onPlayAgain,
                  ),
                  const SizedBox(height: 12),
                ],
                OutlinedButton(onPressed: onExit, child: Text('game.mainMenu'.tr())),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Reconnecting extends StatelessWidget {
  const _Reconnecting();

  @override
  Widget build(BuildContext context) => Positioned(
    top: 8,
    left: 16,
    right: 16,
    child: Align(
      child: Material(
        color: context.colors.inverseSurface,
        shape: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: context.colors.onInverseSurface),
              ),
              const SizedBox(width: 12),
              Text(
                'online.reconnecting'.tr(),
                style: context.text.labelLarge?.copyWith(color: context.colors.onInverseSurface),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.message, required this.onExit});

  final IconData icon;
  final String message;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.surface,
    child: EmptyState(
      icon: icon,
      text: message,
      action: OutlinedButton(onPressed: onExit, child: Text('game.mainMenu'.tr())),
    ),
  );
}
