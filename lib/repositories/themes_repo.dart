import 'package:anime_themes_player/models/api_response.dart';
import 'package:anime_themes_player/repositories/graphql_api.dart';
import 'package:anime_themes_player/repositories/graphql_mappers.dart';
import 'package:get/get.dart';

class ThemesRepository extends GetConnect {
  static const int pageSize = 15;
  final GraphQLApi _gql = GraphQLApi.instance;

  ApiResponse _fail(GqlResult result) =>
      ApiResponse(status: false, message: result.error ?? '');

  Future<ApiResponse> getAnimeFromSlug(String slug) => _animeBySlug(slug);

  Future<ApiResponse> loadAnimeCompleteFromSlug(String slug) =>
      _animeBySlug(slug);

  Future<ApiResponse> _animeBySlug(String slug) async {
    final result = await _gql.execute(
      '''
query AnimeBySlug(\$slug: String!) { anime(slug: \$slug) { $animeSearchFields } }''',
      variables: {'slug': slug},
    );
    if (!result.ok) return _fail(result);
    final anime = result.data!['anime'];
    if (anime == null) {
      return ApiResponse(status: false, message: 'Anime not found');
    }
    return ApiResponse(
      status: true,
      message: 'Anime Data fetched successfully',
      data: {'anime': animeToLegacy(anime)},
    );
  }

  Future<ApiResponse> getAnimesFromMalIds(List<String> malIds) async {
    final ids = malIds.map(int.tryParse).whereType<int>().toList();
    if (ids.isEmpty) {
      return ApiResponse(
          status: true, message: 'No anime found', data: {'anime': []});
    }
    final result = await _gql.execute(
      '''
query AnimeByMalIds(\$id: [Int!]) {
  filterAnimeByExternalSite(site: MAL, id: \$id) { $animeSearchFields }
}''',
      variables: {'id': ids},
    );
    if (!result.ok) return _fail(result);
    return ApiResponse(
      status: true,
      message: 'Anime Data fetched successfully',
      data: {
        'anime': (result.data!['filterAnimeByExternalSite'] as List<dynamic>)
            .map(animeToLegacy)
            .toList(),
      },
    );
  }

  /// `links.next` carries the end cursor (null when there are no more pages).
  Future<ApiResponse> searchByAnimeYearSeason(int year, String season,
      {String? after}) async {
    final result = await _gql.execute(
      '''
query AnimeBySeason(\$filter: AnimeFilterInput, \$pagination: PaginationInput) {
  animeConnection(filter: \$filter, sort: [TITLE_ROMAJI], pagination: \$pagination) {
    pageInfo { hasNextPage endCursor }
    nodes { $animeSearchFields }
  }
}''',
      variables: {
        'filter': {'season': season.toUpperCase(), 'year': year},
        'pagination': {'first': pageSize, if (after != null) 'after': after},
      },
    );
    if (!result.ok) return _fail(result);
    final connection = result.data!['animeConnection'];
    final pageInfo = connection['pageInfo'];
    return ApiResponse(
      status: true,
      message: 'Anime were retrieved successfully',
      data: {
        'anime':
            (connection['nodes'] as List<dynamic>).map(animeToLegacy).toList(),
        'links': {
          'next': pageInfo['hasNextPage'] == true ? pageInfo['endCursor'] : null
        },
      },
    );
  }
}
