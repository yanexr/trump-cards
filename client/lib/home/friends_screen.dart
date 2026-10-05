import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';
import '../game/duo_screen.dart';
import '../game/engine.dart';
import '../game/game_screen.dart';
import '../game/online.dart';
import '../game/session.dart';
import '../theme.dart';
import '../ui.dart';
import 'lobby_screen.dart';
import 'setup_sheet.dart';

void launchHotSeat(BuildContext context, Setup setup, {bool replace = false}) {
  final deck = context.read<Library>().deck;
  final game = Game.deal(deck, [for (final name in setup.names) Player(name)], setup.cards);
  final route = MaterialPageRoute<void>(
    builder: (_) => GameScreen(
      session: LocalSession(game),
      ranked: false,
      onPlayAgain: () => launchHotSeat(context, setup, replace: true),
    ),
  );
  replace ? Navigator.of(context).pushReplacement(route) : Navigator.of(context).push(route);
}

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  OnlineClient get _client => OnlineClient(playerName(context.read<Settings>()));

  void _openLobby(OnlineClient client, {int cards = 8}) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LobbyScreen(client: client, cards: cards),
    ),
  );

  Future<void> _hotSeat() async {
    final setup = await showSetup(context, Mode.hotSeat);
    if (setup != null && mounted) launchHotSeat(context, setup);
  }

  Future<void> _duo() async {
    final setup = await showSetup(context, Mode.duo);
    if (setup == null || !mounted) return;
    final game = DuoGame(context.read<Library>().deck, setup.cards, youBegin: setup.youBegin);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DuoScreen(game: game)));
  }

  Future<void> _create() async {
    final setup = await showSetup(context, Mode.online);
    if (setup == null || !mounted) return;
    final client = _client..create({'deck': context.read<Library>().deck.name, 'cards': setup.cards});
    _openLobby(client, cards: setup.cards);
  }

  Future<void> _join() async {
    final code = await showSheet<String>(context, (_) => const _JoinSheet());
    if (code == null || !mounted) return;
    _openLobby(_client..join(code));
  }

  void _quickMatch() {
    final deck = context.read<Library>().deck;
    _openLobby(_client..quickMatch('${deck.id}'), cards: (deck.cards.length ~/ 2).clamp(1, 8));
  }

  @override
  Widget build(BuildContext context) {
    final deck = context.watch<Library>().deck;
    return Scaffold(
      appBar: AppBar(title: Text('friends.title'.tr())),
      body: ListView(
        padding: pagePadding(context),
        children: [
          const NameField(),
          SectionTitle('friends.together'.tr()),
          Group(
            children: [
              _Option(
                icon: Icons.swap_horiz_rounded,
                color: green,
                title: 'friends.hotSeat'.tr(),
                subtitle: 'friends.hotSeatHint'.tr(),
                onTap: _hotSeat,
              ),
              _Option(
                icon: Icons.phone_android_rounded,
                color: const Color(0xFF0EA5A0),
                title: 'friends.duo'.tr(),
                subtitle: 'friends.duoHint'.tr(),
                onTap: _duo,
              ),
            ],
          ),
          SectionTitle('friends.online'.tr()),
          Group(
            children: [
              _Option(
                icon: Icons.add_rounded,
                color: blue,
                title: 'friends.create'.tr(),
                subtitle: 'friends.createHint'.tr(),
                onTap: _create,
              ),
              _Option(
                icon: Icons.pin_rounded,
                color: purple,
                title: 'friends.join'.tr(),
                subtitle: 'friends.joinHint'.tr(),
                onTap: _join,
              ),
              _Option(
                icon: Icons.bolt_rounded,
                color: drawColor,
                title: 'friends.quick'.tr(),
                subtitle: deck.userCreated
                    ? 'friends.quickUnavailable'.tr()
                    : 'friends.quickHint'.tr(args: [deckText(deck.name)]),
                onTap: deck.userCreated ? null : _quickMatch,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.5 : 1,
    child: Tile(
      icon: icon,
      color: color,
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Icon(Icons.chevron_right_rounded, color: context.colors.onSurfaceVariant),
    ),
  );
}

class _JoinSheet extends StatefulWidget {
  const _JoinSheet();

  @override
  State<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends State<_JoinSheet> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    if (_code.text.length == 4) Navigator.pop(context, _code.text);
  }

  @override
  Widget build(BuildContext context) {
    final text = _code.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: 'friends.join'.tr(),
          subtitle: 'friends.enterCode'.tr(),
          icon: Icons.pin_rounded,
          color: purple,
        ),
        GestureDetector(
          onTap: _focus.requestFocus,
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 76,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: i == text.length ? purple : context.colors.surfaceContainerHighest,
                            width: i == text.length ? 2.5 : 1.5,
                          ),
                        ),
                        child: Text(i < text.length ? text[i] : '', style: context.text.displaySmall),
                      ),
                    ),
                ],
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _code,
                    focusNode: _focus,
                    autofocus: true,
                    maxLength: 4,
                    showCursor: false,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        BigButton(
          label: 'friends.joinAction'.tr(),
          icon: Icons.login_rounded,
          color: purple,
          height: 68,
          onPressed: text.length == 4 ? _submit : null,
        ),
      ],
    );
  }
}
