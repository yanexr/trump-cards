import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/config.dart';
import '../core/images.dart';
import '../core/models.dart';
import 'engine.dart';
import 'session.dart';

enum OnlineState { connecting, searching, lobby, playing, failed }

typedef Message = Map<String, dynamic>;

/// The connection to the game server: finding or creating a game, the lobby
/// and the stream of game events. When the connection drops during a game it
/// reconnects and catches up on the events it missed.
class OnlineClient extends ChangeNotifier {
  OnlineClient(this.name);

  final String name;

  OnlineState state = OnlineState.connecting;
  String code = '';
  List<String> players = const [];
  int me = 0;
  int host = 0;
  Message info = const {};
  Message? started;
  String? error;
  bool reconnecting = false;

  WebSocketChannel? _channel;
  String _token = '';
  int _lastSeq = -1;
  bool _closed = false;
  Completer<void>? _rejoined;
  Timer? _heartbeat;
  DateTime _lastHeard = DateTime.now();
  void Function(Message)? _listener;
  final _buffer = <Message>[];

  bool get isHost => me == host;

  set listener(void Function(Message)? listener) {
    _listener = listener;
    if (listener != null) {
      for (final message in _buffer) {
        listener(message);
      }
      _buffer.clear();
    }
  }

  Future<void> create(Message info) => _begin({'type': 'create', 'name': name, 'info': info});
  Future<void> join(String code) => _begin({'type': 'join', 'name': name, 'code': code});
  Future<void> quickMatch(String deck) => _begin({'type': 'quick', 'name': name, 'deck': deck});

  Future<void> _begin(Message first) async {
    if (!await _connect(first)) _fail('online.connectionFailed'.tr());
  }

  Future<bool> _connect(Message first) async {
    try {
      final channel = WebSocketChannel.connect(Uri.parse(serverUrl));
      await channel.ready.timeout(const Duration(seconds: 10));
      _channel = channel;
      _lastHeard = DateTime.now();
      channel.stream.listen(_onData, onDone: () => _onClosed(channel), onError: (_) => _onClosed(channel));
      _heartbeat ??= Timer.periodic(const Duration(seconds: 15), (_) => _checkConnection());
      _send(first);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _send(Message message) => _channel?.sink.add(jsonEncode(message));

  void start(Message data) => _send({'type': 'start', 'players': players.length, 'data': data});

  void sendEvent(Message data) => _send({'type': 'event', 'data': data});

  void _onData(dynamic raw) {
    _lastHeard = DateTime.now();
    final message = jsonDecode(raw as String) as Message;
    switch (message['type']) {
      case 'pong':
        return;
      case 'joined':
        _applyPlayers(message);
        code = message['code'] as String;
        _token = message['token'] as String;
        info = message['info'] as Message;
        if (state != OnlineState.playing && message['started'] != true) state = OnlineState.lobby;
        reconnecting = false;
        _rejoined?.complete();
        _rejoined = null;
      case 'players':
        _applyPlayers(message);
      case 'waiting':
        state = OnlineState.searching;
      case 'error':
        if (state == OnlineState.lobby || state == OnlineState.playing && !reconnecting) {
          error = message['reason'] as String;
        } else {
          _fail(message['reason'] as String);
        }
      default:
        if (message['seq'] != null) _lastSeq = message['seq'] as int;
        if (message['type'] == 'started') {
          started = message;
          state = OnlineState.playing;
        } else if (_listener != null) {
          _listener!(message);
        } else {
          _buffer.add(message);
        }
    }
    notifyListeners();
  }

  void _applyPlayers(Message message) {
    players = [for (final p in message['players'] as List) p as String];
    me = message['you'] as int;
    host = message['host'] as int;
  }

  String? takeError() {
    final result = error;
    error = null;
    return result;
  }

  void _fail(String reason) {
    state = OnlineState.failed;
    error = reason;
    reconnecting = false;
    _heartbeat?.cancel();
    notifyListeners();
  }

  void _checkConnection() {
    if (_closed) return;
    if (DateTime.now().difference(_lastHeard) > const Duration(seconds: 40)) {
      final channel = _channel;
      if (channel != null) _onClosed(channel);
      return;
    }
    _send({'type': 'ping'});
  }

  void _onClosed(WebSocketChannel channel) {
    if (_closed || channel != _channel) return;
    _channel = null;
    channel.sink.close();
    if (state == OnlineState.playing) {
      if (!reconnecting) _reconnect();
    } else if (state != OnlineState.failed) {
      _fail('online.connectionLost'.tr());
    }
  }

  Future<void> _reconnect() async {
    reconnecting = true;
    notifyListeners();
    for (var attempt = 0; attempt < 8 && !_closed && reconnecting; attempt++) {
      await Future<void>.delayed(Duration(seconds: min(1 << attempt, 10)));
      if (_closed || !reconnecting) return;
      _rejoined = Completer<void>();
      if (await _connect({'type': 'rejoin', 'code': code, 'token': _token, 'since': _lastSeq})) {
        try {
          await _rejoined!.future.timeout(const Duration(seconds: 6));
          return;
        } catch (_) {
          _channel?.sink.close();
        }
      }
    }
    if (!_closed && reconnecting) _fail('online.connectionLost'.tr());
  }

  @visibleForTesting
  void dropConnection() => _channel?.sink.close();

  void leave() {
    if (_closed) return;
    _closed = true;
    _heartbeat?.cancel();
    _send({'type': 'leave'});
    _channel?.sink.close();
  }

  @override
  void dispose() {
    leave();
    super.dispose();
  }
}

/// A game played over the network. Every player's device applies the same
/// choices in the same order, so all of them see the same game.
class OnlineGame extends GameSession {
  OnlineGame._(super.game, this.client) {
    client.listener = _onMessage;
    onTurn();
  }

  factory OnlineGame.fromStart(OnlineClient client) {
    final message = client.started!;
    final data = message['data'] as Message;
    final deck = Deck.fromJson(data['deck'] as Message);
    final cards = {for (final c in deck.cards) c.id: c};
    final names = [for (final n in message['players'] as List) n as String];
    final hands = data['hands'] as List;
    final players = [
      for (var i = 0; i < names.length; i++)
        Player(names[i], hand: [for (final id in hands[i] as List) cards[id as int]!]),
    ];
    peerImages.value = {};
    return OnlineGame._(Game(deck, players, turn: data['turn'] as int), client);
  }

  final OnlineClient client;
  bool _sent = false;

  @override
  int get viewer => client.me;

  @override
  bool get canChoose => super.canChoose && !_sent;

  @override
  void choose(int attribute) {
    if (!canChoose) return;
    _sent = true;
    client.sendEvent({'t': 'choose', 'a': attribute});
    notifyListeners();
  }

  @override
  void onTurn() => _sent = false;

  void _onMessage(Message message) {
    switch (message['type']) {
      case 'event':
        final data = message['data'] as Message;
        if (data['t'] == 'choose') {
          receive(message['from'] as int, data['a'] as int);
        } else if (data['t'] == 'image') {
          peerImages.value = {
            ...peerImages.value,
            'peer:${data['id']}': UriData.parse(data['src'] as String).contentAsBytes(),
          };
        }
      case 'left':
        leave(message['index'] as int);
    }
  }

  @override
  void dispose() {
    client.listener = null;
    client.dispose();
    super.dispose();
  }
}

/// What the host sends to start a game: the cards that were dealt and who
/// holds which. Pictures from the device are replaced by `peer:` references and
/// sent as separate small events.
Future<void> startOnlineGame(OnlineClient client, Deck deck, int cardsPerPlayer) async {
  final game = Game.deal(deck, [for (final name in client.players) Player(name)], cardsPerPlayer);
  final shared = [
    for (final c in game.deck.cards)
      if (c.image.startsWith('local:') || c.image.startsWith('data:')) c,
  ];
  final sharedIds = {for (final c in shared) c.id};
  final json = game.deck.toJson();
  for (final card in json['cards'] as List) {
    if (sharedIds.contains(card['id'])) card['imagePath'] = 'peer:${card['id']}';
  }
  client.start({
    'deck': json,
    'hands': [
      for (final p in game.players) [for (final c in p.hand) c.id],
    ],
    'turn': Random().nextInt(game.players.length),
  });
  for (final card in shared) {
    final src = await LocalImages.forNetwork(card.image);
    if (src != null) client.sendEvent({'t': 'image', 'id': card.id, 'src': src});
  }
}
