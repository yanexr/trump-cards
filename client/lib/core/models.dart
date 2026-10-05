import 'dart:math';

class Attribute {
  const Attribute({required this.label, required this.measure, required this.higherIsBetter});

  final String label;
  final String measure;
  final bool higherIsBetter;

  factory Attribute.fromJson(Map<String, dynamic> json) => Attribute(
    label: json['label'] as String,
    measure: json['measurementType'] as String? ?? 'count',
    higherIsBetter: json['isHigherBetter'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {'measurementType': measure, 'isHigherBetter': higherIsBetter, 'label': label};
}

class GameCard {
  const GameCard({
    required this.id,
    required this.name,
    required this.values,
    this.subtitle = '',
    this.image = '',
    this.imageAttribution = '',
    this.imageLicense = '',
  });

  final int id;
  final String name;
  final String subtitle;
  final String image;
  final String imageAttribution;
  final String imageLicense;
  final List<double> values;

  bool get isUserCreated => id <= 0;

  factory GameCard.fromJson(Map<String, dynamic> json, {String assetBase = ''}) => GameCard(
    id: json['id'] as int,
    name: json['name'] as String,
    subtitle: json['subtitle'] as String? ?? '',
    image: resolvePath(json['imagePath'] as String? ?? '', assetBase),
    imageAttribution: json['imageAttr'] as String? ?? '',
    imageLicense: json['imageLic'] as String? ?? '',
    values: [for (final v in json['values'] as List) (v as num).toDouble()],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'subtitle': subtitle,
    'imagePath': image,
    'imageAttr': imageAttribution,
    'imageLic': imageLicense,
    'values': [for (final v in values) v == v.roundToDouble() && v.abs() < 1e15 ? v.toInt() : v],
  };

  GameCard copyWith({
    String? name,
    String? subtitle,
    String? image,
    String? imageAttribution,
    String? imageLicense,
    List<double>? values,
  }) => GameCard(
    id: id,
    name: name ?? this.name,
    subtitle: subtitle ?? this.subtitle,
    image: image ?? this.image,
    imageAttribution: imageAttribution ?? this.imageAttribution,
    imageLicense: imageLicense ?? this.imageLicense,
    values: values ?? this.values,
  );
}

class Deck {
  const Deck({
    required this.id,
    required this.name,
    required this.attributes,
    required this.cards,
    this.thumbnail = '',
    this.background = '',
    this.userCreated = false,
  });

  final int id;
  final String name;
  final String thumbnail;
  final String background;
  final List<Attribute> attributes;
  final List<GameCard> cards;
  final bool userCreated;

  static const minCardsToPlay = 8;

  bool get playable => cards.length >= minCardsToPlay;

  String get cover => !userCreated && thumbnail.isNotEmpty ? thumbnail : cards.firstOrNull?.image ?? '';

  factory Deck.fromJson(Map<String, dynamic> json, {String assetBase = '', bool userCreated = false}) {
    final attributes = [for (final a in json['characteristics'] as List) Attribute.fromJson(a as Map<String, dynamic>)];
    return Deck(
      id: json['id'] as int,
      name: json['name'] as String,
      thumbnail: resolvePath(json['thumbnailPath'] as String? ?? '', assetBase),
      background: resolvePath(json['backgroundPath'] as String? ?? '', assetBase),
      attributes: attributes,
      userCreated: userCreated,
      cards: [
        for (final c in json['cards'] as List)
          _fitValues(GameCard.fromJson(c as Map<String, dynamic>, assetBase: assetBase), attributes.length),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'thumbnailPath': thumbnail,
    'backgroundPath': background,
    'characteristics': [for (final a in attributes) a.toJson()],
    'cards': [for (final c in cards) c.toJson()],
  };

  Deck copyWith({String? name, String? background, List<Attribute>? attributes, List<GameCard>? cards}) => Deck(
    id: id,
    name: name ?? this.name,
    thumbnail: thumbnail,
    background: background ?? this.background,
    attributes: attributes ?? this.attributes,
    cards: cards ?? this.cards,
    userCreated: userCreated,
  );

  Deck withCards(List<GameCard> cards) => copyWith(cards: cards);

  int nextCardId() => cards.fold(1, (lowest, c) => min(lowest, c.id)) - 1;

  /// How good [value] is for attribute [index] compared to the cards of this
  /// deck, from 0 (worst) to 1 (best).
  double strength(int index, double value) {
    if (cards.isEmpty) return 0.5;
    final higher = attributes[index].higherIsBetter;
    var score = 0.0;
    for (final c in cards) {
      final other = c.values[index];
      if (other == value) {
        score += 0.5;
      } else if ((value > other) == higher) {
        score += 1;
      }
    }
    return score / cards.length;
  }

  static GameCard _fitValues(GameCard card, int length) {
    if (card.values.length == length) return card;
    final values = [for (var i = 0; i < length; i++) i < card.values.length ? card.values[i] : 0.0];
    return card.copyWith(values: values);
  }
}

/// Image paths in deck files are either absolute (http, data, asset) or
/// relative to the deck's asset folder.
String resolvePath(String path, String assetBase) {
  const absolute = ['http', 'data:', 'local:', 'assets/'];
  if (path.isEmpty || assetBase.isEmpty || absolute.any(path.startsWith)) return path;
  return '$assetBase/$path';
}
