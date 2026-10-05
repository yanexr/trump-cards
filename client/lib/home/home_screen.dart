import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/images.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../decks/library_screen.dart';
import '../game/engine.dart';
import '../game/game_screen.dart';
import '../game/session.dart';
import '../theme.dart';
import '../ui.dart';
import 'friends_screen.dart';
import 'setup_sheet.dart';

void launchSingle(BuildContext context, Setup setup, {bool replace = false}) {
  final settings = context.read<Settings>();
  final deck = context.read<Library>().deck;
  final game = Game.deal(deck, [Player(playerName(settings)), Player('game.computer'.tr(), bot: true)], setup.cards);
  final session = LocalSession(game, level: setup.difficulty);
  final route = MaterialPageRoute<void>(
    builder: (_) => GameScreen(session: session, onPlayAgain: () => launchSingle(context, setup, replace: true)),
  );
  replace ? Navigator.of(context).pushReplacement(route) : Navigator.of(context).push(route);
}

void open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _playSingle(BuildContext context) async {
    final setup = await showSetup(context, Mode.single);
    if (setup != null && context.mounted) launchSingle(context, setup);
  }

  @override
  Widget build(BuildContext context) {
    final deck = context.watch<Library>().deck;
    final actions = [
      BigButton(
        label: 'home.single'.tr(),
        icon: Icons.person_rounded,
        color: blue,
        onPressed: deck.playable ? () => _playSingle(context) : null,
      ),
      BigButton(
        label: 'home.multi'.tr(),
        icon: Icons.groups_rounded,
        color: green,
        onPressed: deck.playable ? () => open(context, const FriendsScreen()) : null,
      ),
      BigButton(
        label: 'home.cards'.tr(),
        icon: Icons.style_rounded,
        color: purple,
        onPressed: () => Navigator.pushNamed(context, '/cards'),
      ),
    ];
    final tile = _DeckTile(deck: deck, onTap: () => Navigator.pushNamed(context, '/card-deck-library'));

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, size) {
          final padding = MediaQuery.paddingOf(context);
          if (size.maxWidth >= 900 && size.maxWidth > size.maxHeight) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, padding.top + 16, 16, padding.bottom + 16),
              child: Row(
                children: [
                  Expanded(child: _Hero(deck: deck)),
                  SizedBox(
                    width: 460,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 36),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Image.asset('assets/images/logo.png', height: 170),
                            const SizedBox(height: 24),
                            tile,
                            const SizedBox(height: 28),
                            for (final a in actions) Padding(padding: const EdgeInsets.only(bottom: 14), child: a),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          const gap = 14.0;
          const buttons = 3 * 76 + 3 * gap;
          final bottom = max(gap, padding.bottom);
          final top = padding.top + gap;
          final heroHeight = (size.maxHeight - top - buttons - bottom).clamp(360.0, 880.0);
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: size.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: top + heroHeight,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(gap, top, gap, 0),
                          child: _Hero(deck: deck, tile: tile),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(gap, gap, gap, bottom),
                        child: Column(
                          children: [
                            for (final (i, a) in actions.indexed) ...[if (i > 0) const SizedBox(height: gap), a],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.deck, this.tile});

  final Deck deck;
  final Widget? tile;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(44),
    child: Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
          child: CardImage(
            deck.background,
            key: ValueKey(deck.background),
            cacheWidth: 1400,
            fallback: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [blue, purple, coral],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x40000000), Color(0x00000000), Color(0x00000000), Color(0x59000000)],
              stops: [0, 0.25, 0.6, 1],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  GlassButton(
                    icon: Icons.info_rounded,
                    tooltip: 'about.title'.tr(),
                    onPressed: () => Navigator.pushNamed(context, '/about'),
                  ),
                  const Spacer(),
                  GlassButton(
                    icon: Icons.emoji_events_rounded,
                    tooltip: 'stats.title'.tr(),
                    onPressed: () => Navigator.pushNamed(context, '/statistics'),
                  ),
                  const SizedBox(width: 10),
                  GlassButton(
                    icon: Icons.settings_rounded,
                    tooltip: 'settings.title'.tr(),
                    onPressed: () => Navigator.pushNamed(context, '/settings'),
                  ),
                ],
              ),
              Expanded(
                child: tile == null
                    ? const SizedBox()
                    : const Center(
                        child: FractionallySizedBox(
                          widthFactor: 0.78,
                          heightFactor: 0.8,
                          child: Image(image: AssetImage('assets/images/logo.png'), fit: BoxFit.contain),
                        ),
                      ),
              ),
              ?tile,
            ],
          ),
        ),
      ],
    ),
  );
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({required this.deck, required this.onTap});

  final Deck deck;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: softShadow(context, 1.6)),
        child: Material(
          color: colors.surfaceContainerLow.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Row(
                children: [
                  CoverImage(image: deck.cover, size: 64),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deckText(deck.name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        Text(
                          deck.playable
                              ? 'home.deckInfo'.tr(args: ['${deck.cards.length}'])
                              : 'home.notEnoughCards'.tr(args: ['${Deck.minCardsToPlay}']),
                          maxLines: 2,
                          style: context.text.bodyMedium?.copyWith(
                            color: deck.playable ? colors.onSurfaceVariant : colors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 52,
                    height: 52,
                    // transparent bg color of the icon button
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow.withValues(alpha: 0),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.sync_rounded, color: colors.onSurface, size: 26),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  }
}
