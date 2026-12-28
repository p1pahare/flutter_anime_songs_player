import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:anime_themes_player/utilities/values.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class GqlResult {
  GqlResult({this.data, this.error, this.networkError = false});
  final Map<String, dynamic>? data;
  final String? error;
  final bool networkError;
  bool get ok => error == null && data != null;
}

class GraphQLApi extends GetConnect {
  GraphQLApi._() {
    userAgent = 'AnimeThemesPlayer';
  }
  static final GraphQLApi instance = GraphQLApi._();

  static const _cookieKey = 'gql_cookies';
  final _box = GetStorage();

  Map<String, String> _readCookies() {
    final raw = _box.read<String>(_cookieKey) ?? '';
    final map = <String, String>{};
    for (final part in raw.split(';')) {
      final idx = part.indexOf('=');
      if (idx > 0) map[part.substring(0, idx).trim()] = part.substring(idx + 1);
    }
    return map;
  }

  String? get storedCookies {
    final map = _readCookies();
    if (map.isEmpty) return null;
    return map.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  Future<void> clearCookies() => _box.remove(_cookieKey);

  Future<void> _saveCookies(Response response) async {
    final header = response.headers?['set-cookie'];
    if (header == null || header.isEmpty) return;
    final map = _readCookies();
    // Split on commas that start a new cookie, not on commas inside "Expires=...".
    for (final cookie in header.split(RegExp(r',(?=\s*[^;,=\s]+=)'))) {
      final pair = cookie.split(';').first;
      final idx = pair.indexOf('=');
      if (idx <= 0) continue;
      final name = pair.substring(0, idx).trim();
      final value = pair.substring(idx + 1);
      if (value.isEmpty || value == 'deleted') {
        map.remove(name);
      } else {
        map[name] = value;
      }
    }
    await _box.write(
        _cookieKey, map.entries.map((e) => '${e.key}=${e.value}').join('; '));
  }

  /// Runs a GraphQL operation. Errors in the `errors` array (HTTP 200) are
  /// surfaced through [GqlResult.error], with validation details when present.
  Future<GqlResult> execute(String query,
      {Map<String, dynamic>? variables}) async {
    try {
      final cookies = storedCookies;
      final response = await post(
        Values.graphqlUrl,
        jsonEncode({'query': query, 'variables': variables ?? {}}),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Origin': Values.siteUrl,
          'Referer': '${Values.siteUrl}/',
          if (cookies != null) 'Cookie': cookies,
        },
      );

      if (response.status.connectionError) {
        return GqlResult(error: Values.noInternetMessage, networkError: true);
      }
      await _saveCookies(response);

      final body = response.bodyString;
      Map<String, dynamic>? json;
      if (body != null && body.isNotEmpty) {
        try {
          json = jsonDecode(body) as Map<String, dynamic>;
        } catch (_) {}
      }
      if (json == null) {
        return GqlResult(error: response.statusText ?? 'Something Went Wrong');
      }

      final errors = json['errors'] as List<dynamic>?;
      if (errors != null && errors.isNotEmpty) {
        log('GraphQL errors: $errors');
        return GqlResult(error: _errorMessage(errors.first));
      }
      return GqlResult(data: json['data'] as Map<String, dynamic>?);
    } on SocketException {
      return GqlResult(error: Values.noInternetMessage, networkError: true);
    } catch (e) {
      return GqlResult(error: e.toString());
    }
  }

  String _errorMessage(dynamic error) {
    final validation = error['extensions']?['validation'];
    if (validation is Map && validation.isNotEmpty) {
      final messages = validation.values
          .expand((v) => v is List ? v : [v])
          .map((v) => v.toString())
          .toSet();
      if (messages.isNotEmpty) return messages.join('\n');
    }
    return error['message']?.toString() ?? 'Something Went Wrong';
  }
}
