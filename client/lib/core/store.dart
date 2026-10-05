import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../game/engine.dart';
import 'config.dart';
import 'images.dart';
import 'measures.dart';
import 'models.dart';

class Settings extends ChangeNotifier {
  Settings(this._prefs);

  final SharedPreferences _prefs;

  ThemeMode get themeMode => ThemeMode.values[(_prefs.getInt('themeMode') ?? 0).clamp(0, 2)];
  int get cardDesign => _prefs.getInt('cardDesign') ?? 0;
  bool get hints => _prefs.getBool('hints') ?? false;
  String get username => _prefs.getString('username') ?? '';
  Difficulty get difficulty => Difficulty.values[(_prefs.getInt('difficulty') ?? 2).clamp(0, 4)];
  int get cardsPerPlayer => _prefs.getInt('cardsPerPlayer') ?? 8;

  int get points => _prefs.getInt('points') ?? 0;
  int get highscore => _prefs.getInt('highscore') ?? 0;
  int get wins => _prefs.getInt('wonGames') ?? 0;
  int get losses => _prefs.getInt('lostGames') ?? 0;

  Unit unit(String measure) {
    final m = measureOf(measure);
    return m.units[(_prefs.getInt(m.settingsKey) ?? 0).clamp(0, m.units.length - 1)];
  }

  int unitIndex(Measure m) => m.units.indexOf(unit(m.key));

  (String, String) format(double base, String measure, String locale) {
    final u = unit(measure);
    return (formatNumber(u.fromBase(base), locale), u.symbol);
  }

  Future<void> _set(String key, Object value) async {
    switch (value) {
      case int v:
        await _prefs.setInt(key, v);
      case bool v:
        await _prefs.setBool(key, v);
      case String v:
        await _prefs.setString(key, v);
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode v) => _set('themeMode', v.index);
  Future<void> setCardDesign(int v) => _set('cardDesign', v);
  Future<void> setHints(bool v) => _set('hints', v);
  Future<void> setUsername(String v) => _set('username', v.trim());
  Future<void> setDifficulty(Difficulty v) => _set('difficulty', v.index);
  Future<void> setCardsPerPlayer(int v) => _set('cardsPerPlayer', v);
  Future<void> setUnit(Measure m, int index) => _set(m.settingsKey, index);

  Future<void> recordGame({required bool won, required int points}) async {
    await _prefs.setInt('points', this.points + points);
    await _prefs.setInt('highscore', max(highscore, points));
    await _prefs.setInt(won ? 'wonGames' : 'lostGames', (won ? wins : losses) + 1);
    notifyListeners();
  }
}

enum DeckSource { bundled, remote, user }

class DeckEntry {
  const DeckEntry(this.source, this.path, this.name, this.count, this.thumbnail);

  final DeckSource source;
  final String path;
  final String name;
  final int count;
  final String thumbnail;

  String get key => '${source.name}:$path';
}

class Library extends ChangeNotifier {
  Library(this._prefs);

  final SharedPreferences _prefs;

  static const _bundledNames = ['cars', 'airplanes', 'rockets'];
  static final _userDeckKey = RegExp(r'^gameCardDeck\d{9}$');

  List<DeckEntry> bundled = [];
  List<DeckEntry> user = [];
  List<DeckEntry> remote = [];
  bool remoteLoading = false;
  bool remoteFailed = false;
  late Deck deck;
  late String selectedKey;

  Future<void> init() async {
    for (final name in _bundledNames) {
      final entry = _entry(
        DeckSource.bundled,
        'assets/decks/$name.json',
        await _read(DeckSource.bundled, 'assets/decks/$name.json'),
      );
      bundled.add(entry);
    }
    await _reloadUser();
    final saved = _prefs.getString('selectedDeck');
    final remotePrefix = '${DeckSource.remote.name}:';
    final entry =
        [...bundled, ...user].where((e) => e.key == saved).firstOrNull ??
        (saved != null && saved.startsWith(remotePrefix)
            ? DeckEntry(DeckSource.remote, saved.substring(remotePrefix.length), '', 0, '')
            : bundled.first);
    try {
      await select(entry).timeout(const Duration(seconds: 5));
    } catch (_) {
      await select(bundled.first);
    }
  }

  DeckEntry _entry(DeckSource source, String path, String json) {
    final deck = _parse(source, path, json);
    return DeckEntry(source, path, deck.name, deck.cards.length, deck.cover);
  }

  Deck _parse(DeckSource source, String path, String json) => Deck.fromJson(
    jsonDecode(json) as Map<String, dynamic>,
    assetBase: switch (source) {
      DeckSource.bundled => path.replaceAll('.json', ''),
      DeckSource.user => 'assets/images',
      DeckSource.remote => '',
    },
    userCreated: source == DeckSource.user,
  );

  Future<String> _read(DeckSource source, String path) async {
    switch (source) {
      case DeckSource.bundled:
        return rootBundle.loadString(path);
      case DeckSource.user:
        return _prefs.getString(path)!;
      case DeckSource.remote:
        final response = await http.get(Uri.parse(path)).timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
        return utf8.decode(response.bodyBytes);
    }
  }

  Future<void> _reloadUser() async {
    user = [];
    for (final key in _prefs.getKeys().where(_userDeckKey.hasMatch)) {
      try {
        user.add(_entry(DeckSource.user, key, _prefs.getString(key)!));
      } catch (_) {}
    }
  }

  Future<void> loadRemote() async {
    remoteLoading = true;
    remoteFailed = false;
    notifyListeners();
    try {
      final index = jsonDecode(await _read(DeckSource.remote, '$dataUrl/serverCardDecks.json')) as List;
      remote = [
        for (final e in index)
          DeckEntry(
            DeckSource.remote,
            e['path'] as String,
            e['name'] as String,
            int.tryParse('${e['numberOfCards']}') ?? 0,
            e['thumbnailPath'] as String? ?? '',
          ),
      ];
    } catch (_) {
      remoteFailed = true;
    }
    remoteLoading = false;
    notifyListeners();
  }

  Future<Deck> open(DeckEntry entry) async {
    final deck = _parse(entry.source, entry.path, await _read(entry.source, entry.path));
    if (deck.userCreated) return deck;
    return deck.withCards([...deck.cards, ..._userCards(deck.id)]);
  }

  Future<void> select(DeckEntry entry) async {
    deck = await open(entry);
    selectedKey = entry.key;
    await _prefs.setString('selectedDeck', entry.key);
    notifyListeners();
  }

  List<GameCard> _userCards(int deckId) {
    try {
      final json = _prefs.getString('gameCards$deckId');
      if (json == null) return [];
      return [for (final c in jsonDecode(json) as List) GameCard.fromJson(c as Map<String, dynamic>)];
    } catch (_) {
      return [];
    }
  }

  Future<void> _persist(Deck deck) async {
    if (deck.userCreated) {
      await _prefs.setString('gameCardDeck${deck.id}', jsonEncode(deck));
      await _reloadUser();
    } else {
      await _prefs.setString('gameCards${deck.id}', jsonEncode(deck.cards.where((c) => c.isUserCreated).toList()));
    }
    this.deck = deck;
    notifyListeners();
  }

  /// Saves a new deck, or the changes to an existing user deck, and selects it.
  Future<void> saveDeck(Deck deck) async {
    await _persist(deck);
    selectedKey = '${DeckSource.user.name}:gameCardDeck${deck.id}';
    await _prefs.setString('selectedDeck', selectedKey);
  }

  Deck newDeck(String name, String background, List<Attribute> attributes) => Deck(
    id: 100000000 + Random().nextInt(900000000),
    name: name,
    background: background,
    attributes: attributes,
    cards: const [],
    userCreated: true,
  );

  Future<void> saveCard(GameCard card) {
    final exists = deck.cards.any((c) => c.id == card.id);
    final cards = exists ? [for (final c in deck.cards) c.id == card.id ? card : c] : [...deck.cards, card];
    return _persist(deck.withCards(cards));
  }

  Future<void> deleteCard(GameCard card) async {
    await LocalImages.delete(card.image);
    await _persist(deck.withCards([...deck.cards]..removeWhere((c) => c.id == card.id)));
  }

  Future<void> deleteDeck(DeckEntry entry) async {
    for (final card in (await open(entry)).cards) {
      await LocalImages.delete(card.image);
    }
    await _prefs.remove(entry.path);
    await _reloadUser();
    if (selectedKey == entry.key) await select(bundled.first);
    notifyListeners();
  }

  Future<void> importDeck(String json) async {
    final decoded = Deck.fromJson(jsonDecode(json) as Map<String, dynamic>, userCreated: true);
    final empty = newDeck(decoded.name, decoded.background, decoded.attributes);
    await saveDeck(empty.withCards(decoded.cards));
  }

  Future<String> exportJson(Deck deck) async {
    final cards = <GameCard>[];
    for (final card in deck.cards) {
      final bytes = card.image.startsWith('local:') ? await LocalImages.bytes(card.image) : null;
      cards.add(bytes == null ? card : card.copyWith(image: 'data:image/jpeg;base64,${base64Encode(bytes)}'));
    }
    return const JsonEncoder.withIndent('  ').convert(deck.withCards(cards));
  }

  String exportCsv(Deck deck) {
    String cell(Object? v) => '"${'$v'.replaceAll('"', '""')}"';
    String unit(Attribute a) {
      final symbol = measureOf(a.measure).units.first.symbol;
      return symbol.isEmpty ? a.label : '${a.label} ($symbol)';
    }

    return [
      [cell('Title'), cell('Subtitle'), ...deck.attributes.map((a) => cell(unit(a)))].join(','),
      for (final c in deck.cards) [cell(c.name), cell(c.subtitle), ...c.values.map(cell)].join(','),
    ].join('\n');
  }
}
