import 'dart:convert';

import 'package:http/http.dart' as http;

/// Fetches avatars from the DiceBear HTTP API (https://www.dicebear.com).
class DiceBearApi {
  DiceBearApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const timeout = Duration(seconds: 15);

  /// The SVG of [style] for [seed]. The same seed always gives the same
  /// avatar; the seed is query-encoded, so any name is safe.
  static Uri avatarUri(String style, String seed) =>
      Uri.https('api.dicebear.com', '/9.x/$style/svg', {'seed': seed});

  /// The avatar's SVG source. Throws [DiceBearException] for an error
  /// answer, and the client's own exceptions when there is no answer.
  Future<String> fetchSvg(String style, String seed) async {
    final response = await _client.get(avatarUri(style, seed)).timeout(timeout);
    if (response.statusCode != 200) {
      throw DiceBearException(response.statusCode, style);
    }
    // DiceBear sends image/svg+xml with no charset, which package:http reads
    // as Latin-1. SVG is UTF-8, and the credits use „ ” quotes.
    return utf8.decode(response.bodyBytes);
  }

  void close() => _client.close();
}

class DiceBearException implements Exception {
  const DiceBearException(this.statusCode, this.style);

  final int statusCode;
  final String style;

  @override
  String toString() => 'DiceBear answered $statusCode for "$style"';
}

/// Who made a style and under which licence, read from the metadata DiceBear
/// puts in every SVG. Several styles are CC BY 4.0, which requires credit.
class AvatarCredit {
  const AvatarCredit({
    required this.title,
    required this.creator,
    this.license,
  });

  final String title;
  final String creator;

  /// For example "CC BY 4.0".
  final String? license;

  /// `null` when [svg] has no title or creator.
  static AvatarCredit? fromSvg(String svg) {
    final title = _tag(svg, 'dc:title');
    final creator = _tag(svg, 'dc:creator');
    if (title == null || creator == null) return null;
    final rights = _tag(svg, 'dc:rights');
    final license = rights == null
        ? null
        : RegExp(r'licensed under „([^”]+)”').firstMatch(rights)?.group(1);
    return AvatarCredit(title: title, creator: creator, license: license);
  }

  static String? _tag(String svg, String name) {
    final text = RegExp('<$name(?: [^>]*)?>([^<]*)</$name>')
        .firstMatch(svg)
        ?.group(1)
        ?.trim();
    return text == null || text.isEmpty ? null : _unescape(text);
  }

  static String _unescape(String text) => text
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&');

  /// "Adventurer by Lisa Wischofsky, CC BY 4.0".
  @override
  String toString() =>
      license == null ? '$title by $creator' : '$title by $creator, $license';
}
