const String _audioFields = 'audio { id basename filename path size link }';

const String _videoFields =
    'id tags resolution nc subbed lyrics uncen source overlap link basename filename path size mimetype $_audioFields';

const String animeSearchFields = '''
id slug year season synopsis format title { romaji }
imagesV2 { facet link }
resourcesV2 { id link externalId site as createdAt updatedAt }
studios { nodes { id name slug } }
themes {
  id type sequence slug group { name }
  song { title { romaji } staff { role as artist { name { main } slug } } }
  entries { id version episodes spoiler nsfw videos { nodes { $_videoFields } } }
}''';

const String themeSearchFields = '''
id type sequence slug group { name }
anime {
  id slug year season synopsis format title { romaji }
  imagesV2 { facet link }
  studios { nodes { id name slug } }
}
song { title { romaji } staff { role as artist { name { main } slug } } }
entries { id version videos { nodes { $_videoFields } } }''';

String _capitalize(String? value) {
  if (value == null || value.isEmpty) return '';
  return value[0].toUpperCase() + value.substring(1).toLowerCase();
}

String _facet(String? facet) =>
    (facet ?? '').split('_').map(_capitalize).join(' ');

String _site(String? site) {
  switch (site) {
    case 'MAL':
      return 'MyAnimeList';
    case 'ANILIST':
      return 'AniList';
    default:
      return site ?? '';
  }
}

List<dynamic> _nodes(dynamic connection) =>
    (connection?['nodes'] as List<dynamic>?) ?? [];

List<Map<String, dynamic>> _images(dynamic images) =>
    ((images as List<dynamic>?) ?? [])
        .map((e) => {'facet': _facet(e['facet']), 'link': e['link']})
        .toList();

List<Map<String, dynamic>> _studios(dynamic studios) => _nodes(studios)
    .map((e) => {'id': e['id'], 'name': e['name'], 'slug': e['slug']})
    .toList();

Map<String, dynamic> _video(dynamic v) {
  final audio = v['audio'];
  return {
    'id': v['id'],
    'basename': v['basename'],
    'filename': v['filename'] ?? '',
    'path': v['path'],
    'size': v['size'],
    'mimetype': v['mimetype'],
    'resolution': v['resolution'],
    'nc': v['nc'],
    'subbed': v['subbed'],
    'lyrics': v['lyrics'],
    'uncen': v['uncen'],
    'source': v['source'],
    'overlap': _capitalize(v['overlap']),
    'tags': v['tags'] ?? '',
    'link': v['link'] ?? '',
    'audio': audio == null
        ? {
            'id': 0,
            'basename': '',
            'filename': '',
            'path': '',
            'size': 0,
            'link': ''
          }
        : {
            'id': audio['id'],
            'basename': audio['basename'],
            'filename': audio['filename'],
            'path': audio['path'],
            'size': audio['size'],
            'link': audio['link'],
          },
  };
}

List<Map<String, dynamic>> _entries(dynamic entries) =>
    ((entries as List<dynamic>?) ?? [])
        .map((e) => {
              'id': e['id'],
              'version': e['version'],
              'episodes': e['episodes'],
              'nsfw': e['nsfw'],
              'spoiler': e['spoiler'],
              'videos': _nodes(e['videos']).map(_video).toList(),
            })
        .toList();

Map<String, dynamic>? _song(dynamic song) {
  if (song == null) return null;
  final staff = ((song['staff'] as List<dynamic>?) ?? []);
  final performers = staff
      .where((s) => (s['role'] ?? '').toString().toLowerCase() == 'performance')
      .toList();
  return {
    'title': song['title']?['romaji'] ?? '',
    'artists': (performers.isEmpty ? staff : performers)
        .map((s) => {
              'name': s['artist']?['name']?['main'] ?? '',
              'slug': s['artist']?['slug'] ?? '',
              'as': s['as'],
            })
        .toList(),
  };
}

Map<String, dynamic> animeToLegacy(dynamic anime) => {
      'name': anime['title']?['romaji'] ?? '',
      'slug': anime['slug'],
      'year': anime['year'],
      'season': _capitalize(anime['season']),
      'media_format': anime['format'] ?? '',
      'synopsis': anime['synopsis'],
      'images': _images(anime['imagesV2']),
      'studios': _studios(anime['studios']),
      'resources': ((anime['resourcesV2'] as List<dynamic>?) ?? [])
          .map((r) => {
                'id': r['id'],
                'link': r['link'],
                'external_id': r['externalId'],
                'site': _site(r['site']),
                'as': r['as'],
                'created_at': r['createdAt'],
                'updated_at': r['updatedAt'],
              })
          .toList(),
      'animethemes': ((anime['themes'] as List<dynamic>?) ?? [])
          .map((t) => {
                'id': t['id'],
                'type': t['type'],
                'sequence': t['sequence'],
                'group': t['group']?['name'],
                'slug': t['slug'],
                'song': _song(t['song']),
                'animethemeentries': _entries(t['entries']),
              })
          .toList(),
    };

Map<String, dynamic> themeToLegacy(dynamic theme) {
  final anime = theme['anime'];
  return {
    'id': theme['id'],
    'type': theme['type'],
    'sequence': theme['sequence'],
    'group': theme['group']?['name'],
    'slug': theme['slug'],
    'anime': {
      'name': anime['title']?['romaji'] ?? '',
      'slug': anime['slug'],
      'year': anime['year'],
      'season': _capitalize(anime['season']),
      'media_format': anime['format'] ?? '',
      'synopsis': anime['synopsis'],
      'images': _images(anime['imagesV2']),
      'studios': _studios(anime['studios']),
    },
    'song': _song(theme['song']),
    'animethemeentries': _entries(theme['entries']),
  };
}

const String playlistTrackFields = '''
id position
video { id basename filename lyrics nc overlap path resolution size source subbed uncen tags link
  audio { id basename filename path size link } }
entry { id episodes notes nsfw spoiler version
  theme { id sequence slug type
    anime { id slug year season synopsis format title { romaji } imagesV2 { id facet path link } }
    song { id title { romaji } staff { role artist { id name { main } slug information } } } } }''';

Map<String, dynamic> playlistToLegacy(dynamic p) => {
      'id': p['id'],
      'name': p['name'],
      'description': p['description'],
      'visibility': p['visibility'],
      'tracks_count': p['tracksCount'],
    };

Map<String, dynamic> playlistTrackToLegacy(dynamic t) {
  final video = t['video'];
  final entry = t['entry'];
  final theme = entry['theme'];
  final anime = theme['anime'];
  final song = theme['song'];
  final staff = ((song?['staff'] as List<dynamic>?) ?? []);
  final performers = staff
      .where((s) => (s['role'] ?? '').toString().toLowerCase() == 'performance')
      .toList();
  return {
    'id': t['id'],
    'video': {
      ..._video(video),
      'overlap': _capitalize(video['overlap']),
    },
    'animethemeentry': {
      'id': entry['id'],
      'episodes': entry['episodes'],
      'notes': entry['notes'],
      'nsfw': entry['nsfw'],
      'spoiler': entry['spoiler'],
      'version': entry['version'],
      'animetheme': {
        'id': theme['id'],
        'sequence': theme['sequence'],
        'slug': theme['slug'],
        'type': theme['type'],
        'anime': {
          'id': anime['id'],
          'name': anime['title']?['romaji'] ?? '',
          'media_format': anime['format'] ?? '',
          'season': _capitalize(anime['season']),
          'slug': anime['slug'],
          'synopsis': anime['synopsis'],
          'year': anime['year'],
          'images': ((anime['imagesV2'] as List<dynamic>?) ?? [])
              .map((i) => {
                    'id': i['id'],
                    'facet': _facet(i['facet']),
                    'path': i['path'],
                    'link': i['link'],
                  })
              .toList(),
        },
        'song': {
          'id': song?['id'] ?? 0,
          'title': song?['title']?['romaji'] ?? '',
          'artists': (performers.isEmpty ? staff : performers)
              .map((s) => {
                    'id': s['artist']?['id'],
                    'name': s['artist']?['name']?['main'] ?? '',
                    'slug': s['artist']?['slug'] ?? '',
                    'information': s['artist']?['information'],
                  })
              .toList(),
        },
      },
    },
  };
}
