import 'package:anime_themes_player/models/api_response.dart';
import 'package:anime_themes_player/repositories/graphql_api.dart';
import 'package:anime_themes_player/repositories/graphql_mappers.dart';
import 'package:get/get.dart';

class PlaylistsRepo extends GetConnect {
  final GraphQLApi _gql = GraphQLApi.instance;

  ApiResponse _fail(GqlResult result) => ApiResponse(
        status: false,
        message: result.error ?? '',
        data: result.networkError ? false : null,
      );

  Future<ApiResponse> getMyPlaylists() async {
    final result = await _gql.execute('''
query MyPlaylists {
  me { playlists(pagination: {first: 100}, sort: [CREATED_AT_DESC]) {
    nodes { id name description visibility tracksCount } } }
}''');
    if (!result.ok) return _fail(result);
    final me = result.data!['me'];
    if (me == null) {
      return ApiResponse(status: false, message: 'User is not logged in');
    }
    return ApiResponse(
      status: true,
      message: 'Playlists retrieved successfully',
      data: {
        'playlists': (me['playlists']['nodes'] as List<dynamic>)
            .map(playlistToLegacy)
            .toList(),
      },
    );
  }

  /// Fetches every page of Playlist.tracks and returns the raw track nodes.
  Future<ApiResponse> _fetchAllTracks(
      String playlistId, String fields) async {
    final nodes = <dynamic>[];
    String? after;
    while (true) {
      final result = await _gql.execute(
        '''
query PlaylistTracks(\$id: String!, \$pagination: PaginationInput) {
  playlist(id: \$id) {
    tracks(sort: [POSITION], pagination: \$pagination) {
      pageInfo { hasNextPage endCursor }
      nodes { $fields }
    }
  }
}''',
        variables: {
          'id': playlistId,
          'pagination': {'first': 100, if (after != null) 'after': after},
        },
      );
      if (!result.ok) return _fail(result);
      final playlist = result.data!['playlist'];
      if (playlist == null) {
        return ApiResponse(status: false, message: 'Playlist not found');
      }
      final tracks = playlist['tracks'];
      nodes.addAll(tracks['nodes'] as List<dynamic>);
      final pageInfo = tracks['pageInfo'];
      if (pageInfo['hasNextPage'] != true || pageInfo['endCursor'] == null) {
        return ApiResponse(status: true, message: '', data: nodes);
      }
      after = pageInfo['endCursor'] as String;
    }
  }

  /// Downloads the whole playlist (all pages).
  Future<ApiResponse> getPlaylistData({required String playlistId}) async {
    final r = await _fetchAllTracks(playlistId, playlistTrackFields);
    if (!r.status) return r;
    return ApiResponse(
      status: true,
      message: 'Tracks retrieved successfully',
      data: {
        'tracks':
            (r.data as List<dynamic>).map(playlistTrackToLegacy).toList()
      },
    );
  }

  Future<ApiResponse> getPlaylistSongs({required String playlistId}) =>
      getPlaylistData(playlistId: playlistId);

  Future<ApiResponse> getPlaylistTracksCount(String playlistId) async {
    final result = await _gql.execute(
      r'''query PlaylistTracksCount($id: String!) { playlist(id: $id) { tracksCount } }''',
      variables: {'id': playlistId},
    );
    if (!result.ok) return _fail(result);
    final playlist = result.data!['playlist'];
    if (playlist == null) {
      return ApiResponse(status: false, message: 'Playlist not found');
    }
    return ApiResponse(
        status: true, message: '', data: playlist['tracksCount'] as int);
  }

  Future<ApiResponse> getPlaylistTrackIds(String playlistId) async {
    final r = await _fetchAllTracks(playlistId, 'id');
    if (!r.status) return r;
    return ApiResponse(
      status: true,
      message: '',
      data: (r.data as List<dynamic>).map((t) => t['id'].toString()).toList(),
    );
  }

  Future<ApiResponse> isTrackInPlaylist({
    required String playlistId,
    required int videoId,
  }) async {
    final result = await _gql.execute(
      r'''query TrackInPlaylist($id: String!, $videoId: Int!) { playlist(id: $id) { tracks(filter: {videoId: $videoId}) { nodes { id } } } }''',
      variables: {'id': playlistId, 'videoId': videoId},
    );
    if (!result.ok) return _fail(result);
    final tracks = result.data!['playlist']?['tracks']?['nodes'] as List<dynamic>?;
    return ApiResponse(
      status: true,
      message: '',
      data: tracks != null && tracks.isNotEmpty,
    );
  }

  Future<ApiResponse> addTrackToPlaylist({
    required String playlistId,
    required int videoId,
    required int entryId,
  }) async {
    final result = await _gql.execute(
      r'''mutation AddTrack($playlist: String!, $input: CreatePlaylistTrackInput!) { createPlaylistTrack(playlist: $playlist, input: $input) { id } }''',
      variables: {
        'playlist': playlistId,
        'input': {'entryId': entryId, 'videoId': videoId},
      },
    );
    return result.ok
        ? ApiResponse(
            status: true,
            message: 'Theme added to playlist',
            data: result.data)
        : _fail(result);
  }

  Future<ApiResponse> deleteTrackFromPlaylist({
    required String playlistId,
    required String trackId,
  }) async {
    final result = await _gql.execute(
      r'''mutation DeleteTrack($id: String!, $playlist: String!) { deletePlaylistTrack(id: $id, playlist: $playlist) }''',
      variables: {'id': trackId, 'playlist': playlistId},
    );
    return result.ok
        ? ApiResponse(
            status: true,
            message: 'Theme removed from playlist',
            data: result.data)
        : _fail(result);
  }

  Future<ApiResponse> createPlaylist({
    required String name,
    required String visibility,
  }) async {
    final result = await _gql.execute(
      r'''mutation CreatePlaylist($input: CreatePlaylistInput!) { createPlaylist(input: $input) { id } }''',
      variables: {
        'input': {'name': name, 'visibility': visibility.toUpperCase()},
      },
    );
    return result.ok
        ? ApiResponse(
            status: true,
            message: 'Playlist created successfully',
            data: result.data)
        : _fail(result);
  }

  Future<ApiResponse> deletePlaylist({
    required String playlistId,
  }) async {
    final result = await _gql.execute(
      r'''mutation DeletePlaylist($id: String!) { deletePlaylist(id: $id) }''',
      variables: {'id': playlistId},
    );
    return result.ok
        ? ApiResponse(
            status: true,
            message: 'Playlist deleted successfully',
            data: result.data)
        : _fail(result);
  }
}
