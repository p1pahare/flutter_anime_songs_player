import 'dart:convert';
import 'package:crypto/crypto.dart';

import 'package:anime_themes_player/models/api_response.dart';
import 'package:anime_themes_player/repositories/graphql_api.dart';
import 'package:get/get.dart';

class UsersRepo extends GetConnect {
  /// Return a Gravatar URL for the given [email]. If [email] is null/empty,
  /// returns a generic Gravatar URL with default avatar.
  String gravatarUrlFromEmail(String? email, {int size = 256}) {
    if (email == null || email.trim().isEmpty) {
      return '';
    }
    final normalized = email.trim().toLowerCase();
    final bytes = utf8.encode(normalized);
    final digest = md5.convert(bytes).toString();
    return 'https://www.gravatar.com/avatar/$digest?s=$size&d=identicon';
  }

  final _gql = GraphQLApi.instance;

  ApiResponse _toApiResponse(GqlResult result, String successMessage) {
    return ApiResponse(
      status: result.ok,
      message: result.ok ? successMessage : (result.error ?? ''),
      data: result.data,
    );
  }

  Future<ApiResponse> loginUser({
    required String email,
    required String password,
    required bool remember,
  }) async {
    final result = await _gql.execute(
      r'''mutation Login($input: LoginInput!) { login(input: $input) { id } }''',
      variables: {
        'input': {'email': email, 'password': password}
      },
    );
    return _toApiResponse(result, 'Logged in successfully');
  }

  Future<ApiResponse> registerUser({
    required String userName,
    required String email,
    required String password,
    required String cPassword,
    required bool terms,
  }) async {
    final result = await _gql.execute(
      r'''mutation Register($input: RegisterInput!) { register(input: $input) { id } }''',
      variables: {
        'input': {
          'name': userName,
          'email': email,
          'password': password,
          'passwordConfirmation': cPassword,
          'terms': terms,
        }
      },
    );
    return _toApiResponse(result, 'Registered successfully');
  }

  Future<ApiResponse> forgotPassword({
    required String email,
  }) async {
    final result = await _gql.execute(
      r'''mutation ForgotPassword($email: String!) { forgotPassword(email: $email) }''',
      variables: {'email': email},
    );
    return _toApiResponse(result, 'Password reset link sent to your email');
  }

  Future<ApiResponse> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    final result = await _gql.execute(
      r'''mutation UpdatePassword($input: UpdatePasswordInput!) { updatePassword(input: $input) }''',
      variables: {
        'input': {
          'currentPassword': currentPassword,
          'newPassword': password,
          'newPasswordConfirmation': passwordConfirmation,
        }
      },
    );
    return _toApiResponse(result, 'Password updated successfully');
  }

  Future<ApiResponse> logoutUser() async {
    final result = await _gql.execute('mutation Logout { logout }');
    await _gql.clearCookies();
    return _toApiResponse(result, 'Logged out successfully');
  }

  Future<ApiResponse> updateUserProfile({
    required String name,
    required String email,
  }) async {
    final result = await _gql.execute(
      r'''mutation UpdateUserInformation($input: UpdateUserInformationInput!) { updateUserInformation(input: $input) }''',
      variables: {
        'input': {'name': name, 'email': email}
      },
    );
    return _toApiResponse(result, 'Profile updated successfully');
  }

  Future<ApiResponse> getUserDetails() async {
    final result = await _gql.execute(
        'query Me { me { id name email emailVerifiedAt roles { id name color priority default } } }');
    if (result.networkError) {
      return ApiResponse(
        status: false,
        message: "No internet connection",
        data: false,
      );
    }
    final me = result.data?['me'];
    if (result.ok && me != null) {
      return ApiResponse(
        status: true,
        message: "User is already logged in",
        data: jsonEncode({'user': me}),
      );
    }
    return ApiResponse(
      status: false,
      message: "User is not logged in",
      data: result.error,
    );
  }
}
