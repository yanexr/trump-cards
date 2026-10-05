import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> flatten(Map<String, dynamic> tree, [String prefix = '']) => {
  for (final e in tree.entries)
    if (e.value is Map<String, dynamic>)
      ...flatten(e.value as Map<String, dynamic>, '$prefix${e.key}.')
    else
      '$prefix${e.key}': e.value as String,
};

void main() {
  final files = Directory('assets/translations').listSync().whereType<File>().where((f) => f.path.endsWith('.json'));
  final languages = {
    for (final f in files)
      f.uri.pathSegments.last.replaceAll('.json', ''): flatten(
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
      ),
  };
  final english = languages['en']!;

  test('every language is present', () {
    expect(languages.keys, containsAll(['en', 'ar', 'de', 'es', 'fr', 'hi', 'it', 'ja', 'ko', 'pt', 'ru', 'uk', 'zh']));
  });

  for (final entry in languages.entries.where((e) => e.key != 'en')) {
    test('${entry.key} has the placeholders of the English texts', () {
      for (final key in entry.value.keys) {
        expect(english, contains(key), reason: '$key is not in en.json');
        expect(
          '{}'.allMatches(entry.value[key]!).length,
          '{}'.allMatches(english[key]!).length,
          reason: '${entry.key}: $key',
        );
      }
    });

    test('${entry.key} translates the interface', () {
      final missing = english.keys.where((k) => !k.startsWith('labels.') && !entry.value.containsKey(k));
      expect(missing, isEmpty);
    });
  }
}
