import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';
import '../game/engine.dart';
import '../theme.dart';
import '../ui.dart';

enum Mode { single, hotSeat, online, duo }

class Setup {
  const Setup({required this.difficulty, required this.cards, required this.names, this.youBegin = true});

  final Difficulty difficulty;
  final int cards;
  final List<String> names;
  final bool youBegin;
}

Future<Setup?> showSetup(BuildContext context, Mode mode) => showSheet<Setup>(context, (_) => _SetupSheet(mode: mode));

/// Number of cards per player that fit in the deck for [players] players.
List<int> cardChoices(int deckSize, int players, {bool duo = false}) {
  final options = duo ? const [8, 12, 16, 20, 30] : const [5, 8, 12, 16, 24];
  final fitting = [
    for (final n in options)
      if (n * (duo ? 1 : players) <= deckSize) n,
  ];
  return fitting.isEmpty ? [duo ? deckSize : deckSize ~/ players] : fitting;
}

class _SetupSheet extends StatefulWidget {
  const _SetupSheet({required this.mode});

  final Mode mode;

  @override
  State<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends State<_SetupSheet> {
  late Difficulty _difficulty;
  late int _cards;
  int _players = 2;
  bool _youBegin = true;
  late final List<TextEditingController> _names;

  @override
  void initState() {
    super.initState();
    final settings = context.read<Settings>();
    _difficulty = settings.difficulty;
    _cards = settings.cardsPerPlayer;
    _names = [
      for (var i = 0; i < 4; i++)
        TextEditingController(
          text: i == 0 && settings.username.isNotEmpty ? settings.username : 'common.playerN'.tr(args: ['${i + 1}']),
        ),
    ];
  }

  @override
  void dispose() {
    for (final c in _names) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final deck = context.read<Library>().deck;
    final players = switch (mode) {
      Mode.hotSeat => _players,
      Mode.online => 4,
      _ => 2,
    };
    final choices = cardChoices(deck.cards.length, players, duo: mode == Mode.duo);
    final cards = choices.contains(_cards) ? _cards : choices.last;
    final (title, icon, color) = switch (mode) {
      Mode.single => ('setup.single'.tr(), Icons.smart_toy_rounded, blue),
      Mode.hotSeat => ('setup.hotSeat'.tr(), Icons.swap_horiz_rounded, green),
      Mode.online => ('setup.online'.tr(), Icons.public_rounded, green),
      Mode.duo => ('setup.duo'.tr(), Icons.phone_android_rounded, green),
    };

    void start() {
      final settings = context.read<Settings>();
      settings.setCardsPerPlayer(cards);
      if (mode == Mode.single) settings.setDifficulty(_difficulty);
      Navigator.pop(
        context,
        Setup(
          difficulty: _difficulty,
          cards: cards,
          names: [for (final c in _names.take(_players)) c.text.trim()],
          youBegin: _youBegin,
        ),
      );
    }

    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Text(text, style: context.text.titleSmall),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(title: title, subtitle: deckText(deck.name), icon: icon, color: color),
        if (mode == Mode.single) ...[
          const SizedBox(height: 8),
          _Levels(selected: _difficulty, onChanged: (d) => setState(() => _difficulty = d)),
        ],
        if (mode == Mode.duo) ...[
          Panel(
            color: green.withValues(alpha: context.dark ? 0.16 : 0.09),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final (i, key) in ['duo.rule1', 'duo.rule2', 'duo.rule3'].indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: green,
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(key.tr(args: ['3']), style: context.text.bodyMedium),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          label('setup.whoBegins'.tr()),
          Segmented<bool>(
            values: const [true, false],
            selected: _youBegin,
            onChanged: (v) => setState(() => _youBegin = v),
            label: (v, _) => Text(v ? 'setup.me'.tr() : 'duo.opponent'.tr()),
          ),
        ],
        if (mode == Mode.hotSeat) ...[
          label('setup.players'.tr()),
          Segmented<int>(
            values: const [2, 3, 4],
            selected: _players,
            onChanged: (v) => setState(() => _players = v),
            label: (v, _) => Text('$v'),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _players; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: _names[i],
                maxLength: 20,
                decoration: InputDecoration(
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(10),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: green,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  counterText: '',
                ),
              ),
            ),
        ],
        label('setup.cards'.tr()),
        Segmented<int>(
          values: choices,
          selected: cards,
          onChanged: (v) => setState(() => _cards = v),
          label: (v, _) => Text('$v'),
        ),
        const SizedBox(height: 28),
        BigButton(
          label: mode == Mode.online ? 'setup.create'.tr() : 'setup.start'.tr(),
          icon: mode == Mode.online ? Icons.add_rounded : Icons.play_arrow_rounded,
          color: color,
          height: 68,
          onPressed: start,
        ),
      ],
    );
  }
}

const _levelColors = [winColor, Color(0xFF7DBB2E), drawColor, Color(0xFFF0642E), loseColor];

class _Levels extends StatelessWidget {
  const _Levels({required this.selected, required this.onChanged});

  final Difficulty selected;
  final ValueChanged<Difficulty> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = _levelColors[selected.index];
    final hint = context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(child: Text('setup.difficulty'.tr(), style: context.text.titleSmall)),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
                child: Text(
                  'setup.${selected.name}'.tr(),
                  style: context.text.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 12,
            activeTrackColor: color,
            inactiveTrackColor: context.colors.surfaceContainer,
            activeTickMarkColor: Colors.white.withValues(alpha: 0.7),
            inactiveTickMarkColor: context.colors.outline.withValues(alpha: 0.5),
            thumbColor: Colors.white,
            overlayColor: color.withValues(alpha: 0.15),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14, elevation: 3, pressedElevation: 6),
            trackShape: const RoundedRectSliderTrackShape(),
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: Slider(
            value: selected.index.toDouble(),
            max: Difficulty.values.length - 1.0,
            divisions: Difficulty.values.length - 1,
            onChanged: (v) => onChanged(Difficulty.values[v.round()]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('setup.veryEasy'.tr(), style: hint),
              Text('setup.veryHard'.tr(), style: hint),
            ],
          ),
        ),
      ],
    );
  }
}
