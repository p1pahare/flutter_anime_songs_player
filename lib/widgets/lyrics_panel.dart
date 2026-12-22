import 'package:anime_themes_player/utilities/lyrics_fetcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

/// Bottom-docked panel (300 logical px = 300dp) showing a song's lyrics as
/// HTML, with Romaji and Kanji tabs.
class LyricsPanel extends StatefulWidget {
  const LyricsPanel({
    super.key,
    required this.animeName,
    required this.themeName,
    required this.onClose,
  });

  static const double height = 500;

  final String animeName;
  final String themeName;
  final VoidCallback onClose;

  @override
  State<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends State<LyricsPanel> {
  late final Future<String> _page;

  @override
  void initState() {
    super.initState();
    // One request serves both tabs.
    _page = fetchLyricsPage(widget.animeName, widget.themeName);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      elevation: 8,
      child: SizedBox(
        height: LyricsPanel.height,
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      widget.themeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    onPressed: widget.onClose,
                  ),
                ],
              ),
              const TabBar(
                tabs: [
                  Tab(text: 'Romaji', height: 36),
                  Tab(text: 'Kanji', height: 36),
                ],
              ),
              Expanded(
                child: FutureBuilder<String>(
                  future: _page,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const _Message('Lyrics not available for this song.');
                    }
                    final page = snapshot.data!;
                    return TabBarView(
                      children: [
                        _LyricsHtml(
                            html: extractLyricsHtml(page, LyricsType.romaji)),
                        _LyricsHtml(
                            html: extractLyricsHtml(page, LyricsType.kanji)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(text, textAlign: TextAlign.center),
        ),
      );
}

class _LyricsHtml extends StatelessWidget {
  const _LyricsHtml({required this.html});
  final String? html;

  // The app font (PT Sans) has no Japanese glyphs; use system CJK fonts so
  // kanji render instead of showing missing-glyph boxes.
  static const _cjkFallback = [
    'Noto Sans CJK JP',
    'Noto Sans JP',
    'Hiragino Sans',
    'sans-serif',
  ];

  @override
  Widget build(BuildContext context) {
    if (html == null) {
      return const _Message('Lyrics not available for this song.');
    }
    final color = Theme.of(context).colorScheme.onSurface;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Html(
        data: html,
        style: {
          'body': Style(margin: Margins.zero),
          'div.line': Style(
            fontFamily: _cjkFallback.first,
            fontFamilyFallback: _cjkFallback,
            fontSize: FontSize(16),
            lineHeight: const LineHeight(1.5),
            color: color,
          ),
          'rt': Style(
            fontFamily: _cjkFallback.first,
            fontFamilyFallback: _cjkFallback,
            fontSize: FontSize(9),
          ),
        },
      ),
    );
  }
}
