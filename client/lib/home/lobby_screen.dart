import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';
import '../game/game_screen.dart';
import '../game/online.dart';
import '../theme.dart';
import '../ui.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key, required this.client, required this.cards});

  final OnlineClient client;
  final int cards;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  bool _handedOver = false;
  bool _starting = false;

  OnlineClient get client => widget.client;

  @override
  void initState() {
    super.initState();
    client.addListener(_onChange);
  }

  void _onChange() {
    final error = client.takeError();
    if (error != null) {
      _starting = false;
      context.message(error, error: true);
    }
    if (client.state == OnlineState.playing && !_handedOver) {
      _handedOver = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => GameScreen(session: OnlineGame.fromStart(client), onPlayAgain: null)),
      );
    } else if (client.state == OnlineState.lobby &&
        client.info['quick'] == true &&
        client.isHost &&
        client.players.length >= 2) {
      _start();
    }
  }

  void _start() {
    if (_starting) return;
    _starting = true;
    startOnlineGame(client, context.read<Library>().deck, widget.cards);
  }

  @override
  void dispose() {
    client.removeListener(_onChange);
    if (!_handedOver) client.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('lobby.title'.tr())),
    body: ListenableBuilder(
      listenable: client,
      builder: (context, _) => switch (client.state) {
        OnlineState.connecting => _Waiting(text: 'lobby.connecting'.tr()),
        OnlineState.searching => _Waiting(
          text: 'lobby.searching'.tr(args: [deckText(context.read<Library>().deck.name)]),
          action: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('common.cancel'.tr())),
        ),
        OnlineState.failed => EmptyState(
          icon: Icons.cloud_off_rounded,
          text: client.error ?? '',
          action: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('common.back'.tr())),
        ),
        _ => _Lobby(client: client, onStart: _start),
      },
    ),
  );
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(strokeWidth: 5, strokeCap: StrokeCap.round),
          ),
          const SizedBox(height: 24),
          Text(text, textAlign: TextAlign.center, style: context.text.titleMedium),
          if (action != null) ...[const SizedBox(height: 24), action!],
        ],
      ),
    ),
  );
}

class _Lobby extends StatelessWidget {
  const _Lobby({required this.client, required this.onStart});

  final OnlineClient client;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final canStart = client.isHost && client.players.length >= 2;
    final quick = client.info['quick'] == true;
    return ListView(
      padding: pagePadding(context),
      children: [
        Panel(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'lobby.code'.tr().toUpperCase(),
                style: context.text.labelMedium?.copyWith(color: colors.onSurfaceVariant, letterSpacing: 1.2),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final digit in client.code.characters)
                    Container(
                      width: 58,
                      height: 72,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: blue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(digit, style: context.text.displaySmall?.copyWith(color: blue)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'lobby.deck'.tr(args: [deckText('${client.info['deck'] ?? ''}')]),
                style: context.text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text('lobby.copy'.tr()),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: client.code));
                  context.message('lobby.copied'.tr());
                },
              ),
            ],
          ),
        ),
        SectionTitle('lobby.players'.tr(args: ['${client.players.length}'])),
        Group(
          children: [
            for (var i = 0; i < client.players.length; i++)
              Tile(
                icon: i == client.host ? Icons.star_rounded : Icons.person_rounded,
                color: i == client.host ? gold : (i == client.me ? blue : colors.onSurfaceVariant),
                title: client.players[i],
                subtitle: i == client.me ? 'lobby.you'.tr() : null,
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (quick)
          _Status(text: 'lobby.starting'.tr())
        else if (client.isHost) ...[
          if (!canStart) _Status(text: 'lobby.needMore'.tr()),
          const SizedBox(height: 12),
          BigButton(
            label: 'lobby.start'.tr(),
            icon: Icons.play_arrow_rounded,
            color: green,
            height: 68,
            onPressed: canStart ? onStart : null,
          ),
        ] else
          _Status(text: 'lobby.waitingForHost'.tr(args: [client.players[client.host]])),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5)),
      const SizedBox(width: 12),
      Flexible(child: Text(text, style: context.text.titleSmall)),
    ],
  );
}
