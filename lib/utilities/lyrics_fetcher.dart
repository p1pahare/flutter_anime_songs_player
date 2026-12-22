import 'package:anime_themes_player/utilities/values.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

enum LyricsType { romaji, kanji }

/// Turns a title into an animesonglyrics.com URL slug:
///  - text in (...) or [...] is dropped
///  - season/part markers are dropped ("2nd season", "season 2", "part 2")
///  - standalone roman numerals are dropped ("II", "III", "IV", ...)
///  - punctuation such as . : ; , ! ? ' is deleted without a separator
///    ("A.I.C.O" -> "aico", "Steins;Gate" -> "steinsgate")
///  - any other run of non-alphanumerics (spaces, "-", "/", "&") becomes "-"
///
/// "Naruto: Shippuden" -> "naruto-shippuden",
/// "My Hero Academia 2nd Season" -> "my-hero-academia".
String slugify(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'\([^)]*\)|\[[^\]]*\]'), ' ')
      .replaceAll(RegExp(r'\b\d+(?:st|nd|rd|th)\s+(?:season|cour|part)\b'), ' ')
      .replaceAll(RegExp(r'\b(?:season|cour|part)\s+(?:\d+|[ivx]+)\b'), ' ')
      // "i", "v" and "x" are left alone: they are real words/letters
      // ("Hunter x Hunter").
      .replaceAll(RegExp(r'\b(?:ii|iii|iv|vi|vii|viii|ix|xi|xii)\b'), ' ')
      .replaceAll(RegExp(r"[.:;,!?'\u2019`\x22*]"), '')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

/// e.g. ("Naruto: Shippuden", "Hotaru no Hikari") ->
/// https://www.animesonglyrics.com/naruto-shippuden/hotaru-no-hikari
String buildLyricsUrl(String animeName, String themeName) =>
    '${Values.lyricsBaseUrl}/${slugify(animeName)}/${slugify(themeName)}';

/// Fetches the animesonglyrics.com page for [animeName] / [themeName] and
/// returns only the lyrics of the requested [type] as an HTML string.
///
/// Each lyric line is returned as `<div class="line">…</div>` (kanji lines keep
/// their `<ruby>` furigana markup) inside a single `<div class="lyrics">`.
/// Returns null if the page has no lyrics of that type (e.g. no Kanji tab).
/// Throws on network / HTTP errors (a 404 means the slug guess was wrong).
Future<String?> fetchLyricsHtml(
        String animeName, String themeName, LyricsType type) async =>
    extractLyricsHtml(await fetchLyricsPage(animeName, themeName), type);

/// Downloads the raw song page, so both lyric types can be extracted from a
/// single request with [extractLyricsHtml].
Future<String> fetchLyricsPage(String animeName, String themeName) async {
  final response = await http.get(
    Uri.parse(buildLyricsUrl(animeName, themeName)),
    headers: {'User-Agent': 'Mozilla/5.0'},
  );
  if (response.statusCode != 200) {
    throw Exception('Failed to load lyrics page (${response.statusCode})');
  }
  return response.body;
}

/// Pure parsing step, split out so it can be tested without network access.
String? extractLyricsHtml(String pageHtml, LyricsType type) {
  final document = html_parser.parse(pageHtml);
  final container = document
      .querySelector(type == LyricsType.romaji ? '.romajilyrics' : '.kanjilyrics');
  if (container == null) return null;

  final buffer = StringBuffer('<div class="lyrics">');
  var count = 0;
  for (final Element line in container.querySelectorAll('.line')) {
    if (type == LyricsType.kanji) _replaceRubyWithReadings(line);
    // Keep only the text/ruby markup; drop site attributes (annotation hooks).
    final inner = line.innerHtml.trim();
    buffer.write('<div class="line">${inner.isEmpty ? '&nbsp;' : inner}</div>');
    count++;
  }
  buffer.write('</div>');
  return count == 0 ? null : buffer.toString();
}

/// Replaces every `<ruby>kanji<rt>reading</rt></ruby>` in [line] with just its
/// hiragana reading, so the kanji (which may not render) are omitted.
void _replaceRubyWithReadings(Element line) {
  for (final ruby in line.querySelectorAll('ruby')) {
    final reading = ruby.querySelector('rt')?.text ?? '';
    ruby.replaceWith(Text(reading));
  }
}
