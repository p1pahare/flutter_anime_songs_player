import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:anime_themes_player/models/api_response.dart';
import 'package:anime_themes_player/repositories/graphql_api.dart';
import 'package:anime_themes_player/repositories/graphql_mappers.dart';
import 'package:anime_themes_player/utilities/functions.dart';
import 'package:get/get.dart';

class AnimeThemeRepository extends GetConnect {
  static const int searchPageSize = 15;
  final GraphQLApi _gql = GraphQLApi.instance;

  Future<ApiResponse> searchAnimeMain(String title, {int page = 1}) async {
    final result = await _gql.execute(
      '''query SearchAnime(\$search: String!, \$first: Int!, \$page: Int!) {
  search(search: \$search, first: \$first, page: \$page) {
    anime { data { $animeSearchFields } pageInfo { hasNextPage } }
  }
}''',
      variables: {'search': title, 'first': searchPageSize, 'page': page},
    );
    if (!result.ok) {
      return ApiResponse(status: false, message: result.error ?? '');
    }
    final anime = result.data!['search']['anime'];
    return ApiResponse(
      status: true,
      message: "Anime were retrieved successfully",
      data: {
        'anime': (anime['data'] as List<dynamic>).map(animeToLegacy).toList(),
        'hasNext': anime['pageInfo']['hasNextPage'] == true,
      },
    );
  }

  Future<ApiResponse> searchAnimethemesMain(String title,
      {int page = 1}) async {
    final result = await _gql.execute(
      '''query SearchThemes(\$search: String!, \$first: Int!, \$page: Int!) {
  search(search: \$search, first: \$first, page: \$page) {
    themes { data { $themeSearchFields } pageInfo { hasNextPage } }
  }
}''',
      variables: {'search': title, 'first': searchPageSize, 'page': page},
    );
    if (!result.ok) {
      return ApiResponse(status: false, message: result.error ?? '');
    }
    final themes = result.data!['search']['themes'];
    return ApiResponse(
      status: true,
      message: "Animethemes were retrieved successfully",
      data: {
        'animethemes': (themes['data'] as List<dynamic>)
            .where((t) => t['song'] != null)
            .map(themeToLegacy)
            .toList(),
        'hasNext': themes['pageInfo']['hasNextPage'] == true,
      },
    );
  }

  Future<ApiResponse> searchAnilistProfile(String title) async {
    try {
      final response =
          await get('https://themes.moe/api/anilist/${percentEncode(title)}');

      String body = response.bodyString ?? 'Something Went Wrong';

      if (response.isOk) {
        log(body);
        if (body.length < 3) {
          return ApiResponse.fromJson(
              {"status": false, "message": "Anilist Profile not Found"});
        }
        return ApiResponse.fromJson({
          "status": true,
          "message": "Anilist profile was retrieved successfully",
          "data": jsonDecode(body)
        });
      } else {
        String message = body;
        log(message);
        return ApiResponse.fromJson({"status": false, "message": message});
      }
    } catch (e) {
      if (e is SocketException) {
        return ApiResponse(
            status: false,
            message:
                "Network Problem Occurred. Kindly check your internet connection.");
      } else {
        return ApiResponse(status: false, message: e.toString());
      }
    }
  }

  Future<ApiResponse> searchMyAnimeListProfile(String title) async {
    try {
      final response =
          await get('https://themes.moe/api/mal/${percentEncode(title)}');

      String body = response.bodyString ?? 'Something Went Wrong';

      if (response.isOk) {
        log(body);
        return ApiResponse.fromJson({
          "status": true,
          "message": "MyAnimeListProfile was retrieved successfully",
          "data": jsonDecode(body)
        });
      } else {
        String message = body;
        log(message);
        return ApiResponse.fromJson({"status": false, "message": message});
      }
    } catch (e) {
      if (e is SocketException) {
        return ApiResponse(
            status: false,
            message:
                "Network Problem Occurred. Kindly check your internet connection.");
      } else {
        return ApiResponse(status: false, message: e.toString());
      }
    }
  }

}
