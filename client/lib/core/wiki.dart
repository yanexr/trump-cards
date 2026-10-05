import 'dart:convert';

import 'package:http/http.dart' as http;

class Article {
  const Article(this.title, this.text, this.url);

  final String title;
  final String text;
  final String url;
}

class CommonsImage {
  const CommonsImage({required this.url, required this.page});

  final String url;
  final String page;
}

final _articles = <String, Article?>{};

Future<Map<String, dynamic>> _query(String host, Map<String, String> params) async {
  final uri = Uri.https(host, '/w/api.php', {
    'action': 'query',
    'format': 'json',
    'formatversion': '2',
    'origin': '*',
    ...params,
  });
  final response = await http.get(uri).timeout(const Duration(seconds: 15));
  return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
}

Future<Article?> fetchArticle(String name, String language) async {
  final key = '$language:$name';
  if (_articles.containsKey(key)) return _articles[key];
  Article? article;
  for (final lang in {language, 'en'}) {
    try {
      final json = await _query('$lang.wikipedia.org', {
        'generator': 'search',
        'gsrsearch': name,
        'gsrlimit': '1',
        'prop': 'extracts|info',
        'exintro': '1',
        'explaintext': '1',
        'inprop': 'url',
        'redirects': '1',
      });
      final page = ((json['query']?['pages'] ?? []) as List).firstOrNull as Map<String, dynamic>?;
      final text = (page?['extract'] as String? ?? '').trim();
      if (text.isNotEmpty) {
        article = Article(page!['title'] as String, text, page['fullurl'] as String);
        break;
      }
    } catch (_) {}
  }
  return _articles[key] = article;
}

/// The first picture on Wikimedia Commons for [title].
Future<CommonsImage?> findImage(String title) async {
  final uri = Uri.https('commons.wikimedia.org', '/w/rest.php/v1/search/page', {'q': title, 'limit': '1'});
  final response = await http.get(uri).timeout(const Duration(seconds: 15));
  final pages = (jsonDecode(utf8.decode(response.bodyBytes))['pages'] ?? []) as List;
  final page = pages.firstOrNull as Map<String, dynamic>?;
  final thumb = page?['thumbnail']?['url'] as String?;
  if (page == null || thumb == null) return null;
  final url = (thumb.startsWith('//') ? 'https:$thumb' : thumb).split('?').first;
  return CommonsImage(
    url: url.replaceFirst(RegExp(r'/\d+px-'), '/960px-'),
    page: 'https://commons.wikimedia.org/wiki/${page['key']}',
  );
}
