import 'dart:developer';

import 'package:anime_themes_player/models/anime.dart';
import 'package:anime_themes_player/models/animethemes.dart';
import 'package:anime_themes_player/models/api_response.dart';
import 'package:anime_themes_player/models/themesmalani.dart';
import 'package:anime_themes_player/repositories/anime_theme_repo.dart';
import 'package:anime_themes_player/repositories/themes_repo.dart';
import 'package:anime_themes_player/utilities/values.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum MediaType { audio, video }

class SearchController extends GetxController {
  AnimeThemeRepository animeThemesRepository = AnimeThemeRepository();
  ThemesRepository themesRepository = ThemesRepository();
  final TextEditingController search = TextEditingController();
  int searchByValue = 0;
  bool loadingSong = false;
  final Set<String> _pendingMalIds = {};
  int _searchPage = 1;
  bool _hasNextPage = false;
  String _activeQuery = '';
  RxList<dynamic> listings = RxList.empty();
  RxStatus status = RxStatus.success();
  RxStatus detailStatus = RxStatus.success();
  List<ThemesMalAni> animeList = [];
  Map<int, String> searchValuesMap = {
    0: 'Anime Title',
    1: 'Theme Title',
    2: 'MyAnimeList Profile',
    3: 'Anilist Profile'
  };
  void changesearchByValue(int? newValue) {
    searchByValue = newValue ?? 0;
    update();
  }

  void onClear() async {
    if (search.text.isNotEmpty) {
      search.clear();
    }
    update();
  }

  void onSearch() async {
    Get.focusScope?.unfocus();
    searchListings();
    update();
  }

  SearchController() {
    scroll.addListener(() async {
      if (scroll.position.maxScrollExtent == scroll.position.pixels) {
        if (!status.isLoadingMore) {
          await fetchMoreEntries();
        }
      }
    });
  }
  int currentIndex = -1;

  ScrollController scroll = ScrollController();

  initalizeLoadingStatus() {}

  Future fetchMoreEntries() async {
    if (searchByValue < 2) {
      if (!_hasNextPage) return;
      await _fetchMoreSearchPage();
      return;
    }
    if (_pendingMalIds.isEmpty) return;
    status = RxStatus.loadingMore();
    update();
    await _loadNextMalBatch();
    status = RxStatus.success();
    update();
  }

  Future _fetchMoreSearchPage() async {
    status = RxStatus.loadingMore();
    update();
    final nextPage = _searchPage + 1;
    final apiResponse = searchByValue == 0
        ? await animeThemesRepository.searchAnimeMain(_activeQuery,
            page: nextPage)
        : await animeThemesRepository.searchAnimethemesMain(_activeQuery,
            page: nextPage);
    if (apiResponse.status) {
      _searchPage = nextPage;
      _hasNextPage = apiResponse.data['hasNext'] == true;
      if (searchByValue == 0) {
        listings.addAll((apiResponse.data['anime'] as List<dynamic>)
            .map((e) => Anime.fromJson(e)));
      } else {
        listings.addAll((apiResponse.data['animethemes'] as List<dynamic>)
            .map((e) => Animethemes.fromJson(e)));
      }
      listings.refresh();
      status = RxStatus.success();
    } else {
      status = RxStatus.error(Values.loadMoreFailed);
    }
    update();
  }

  Future fetchAnimeLists() async {
    status = RxStatus.loadingMore();
    _pendingMalIds
      ..clear()
      ..addAll(animeList.map<String>((e) => "${e.malID}").toSet());
    await _loadNextMalBatch();
    status = RxStatus.success();
  }

  Future _loadNextMalBatch() async {
    final batch = _pendingMalIds.take(ThemesRepository.pageSize).toList();
    _pendingMalIds.removeAll(batch);
    final List<Anime?> animeMain = await animesFromMalIds(batch);
    if (animeMain.isNotEmpty) {
      listings.addAll(animeMain);
      listings.refresh();
      update();
    }
  }

  searchListings() async {
    listings.clear();
    status = RxStatus.loading();
    currentIndex = -1;
    _searchPage = 1;
    _hasNextPage = false;
    _activeQuery = search.text;
    ApiResponse apiResponse;
    switch (searchByValue) {
      case 0:
        apiResponse = await animeThemesRepository.searchAnimeMain(search.text);
        if (apiResponse.status) {
          _hasNextPage = apiResponse.data['hasNext'] == true;
          listings.addAll((apiResponse.data['anime'] as List<dynamic>)
              .map((e) => Anime.fromJson(e))
              .toList());
          listings.refresh();
        }
        break;
      case 1:
        apiResponse =
            await animeThemesRepository.searchAnimethemesMain(search.text);
        if (apiResponse.status) {
          _hasNextPage = apiResponse.data['hasNext'] == true;
          listings.addAll((apiResponse.data['animethemes'] as List<dynamic>)
              .map((e) => Animethemes.fromJson(e))
              .toList());
          listings.refresh();
        }
        break;
      case 2:
        apiResponse =
            await animeThemesRepository.searchMyAnimeListProfile(search.text);
        if (apiResponse.status) {
          animeList = (apiResponse.data as List<dynamic>)
              .map((e) => ThemesMalAni.fromJson(e))
              .toList();
          await fetchAnimeLists();
        }
        break;
      default:
        apiResponse =
            await animeThemesRepository.searchAnilistProfile(search.text);
        if (apiResponse.status) {
          animeList = (apiResponse.data as List<dynamic>)
              .map((e) => ThemesMalAni.fromJson(e))
              .toList();
          await fetchAnimeLists();
        }
    }
    if (apiResponse.status) {
      if (listings.isEmpty) {
        status = RxStatus.empty();
      } else {
        status = RxStatus.success();
      }
    } else {
      status = RxStatus.error(apiResponse.message);
    }
    update();
  }


  Future<Anime?> slugToMalId(String slug) async {
    loadingSong = true;
    update();
    ApiResponse apiResponse = await themesRepository.getAnimeFromSlug(slug);
    loadingSong = false;
    update();
    if (apiResponse.status) {
      return Anime.fromJson(apiResponse.data['anime']);
    }
    return null;
  }

  Future<List<Anime?>> animesFromMalIds(List<String> malIds) async {
    final ApiResponse apiResponse =
        await themesRepository.getAnimesFromMalIds(malIds);
    if (apiResponse.status) {
      return (apiResponse.data['anime'] as List<dynamic>)
          .map<Anime>((e) => Anime.fromJson(e))
          .toList();
    }
    return [];
  }

    Future<Anime?> animeFullFromSlug(String slug, {bool isAlreadyFetched = false}) async {
    detailStatus = isAlreadyFetched ? RxStatus.success() : RxStatus.loading();
      update();
    if(!isAlreadyFetched){
    final ApiResponse apiResponse =  await themesRepository.loadAnimeCompleteFromSlug(slug);

      if (apiResponse.status && apiResponse.data['anime'] != null) {
        detailStatus = RxStatus.success();
        update();
        return Anime.fromJson(apiResponse.data['anime']);
      } else {
        detailStatus = RxStatus.error(apiResponse.message);
        update();
        return null;
      }
    }
    return null;
  }

  @override
  void dispose() {
    log("dispose");
    scroll.dispose();
    themesRepository.dispose();
    animeThemesRepository.dispose();
    listings.clear();
    super.dispose();
  }
}
