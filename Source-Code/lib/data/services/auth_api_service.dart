import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/constants/app_constants.dart';
import '../../models/user_data.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  const ApiException(this.message, {this.statusCode = 0});

  @override
  String toString() => message;
}

class AuthSessionResponse {
  final String token;
  final UserAccount user;

  const AuthSessionResponse({
    required this.token,
    required this.user,
  });
}

class ForgotPasswordResponse {
  final bool accountFound;
  final String message;
  final String? devResetCode;

  const ForgotPasswordResponse({
    required this.accountFound,
    required this.message,
    this.devResetCode,
  });
}

class RemoteUserData {
  final Set<String> bookmarkedIds;
  final Map<String, ProcedureProgress> progressByProcedure;
  final List<String> recentSearches;
  final String? lastProcedureId;

  const RemoteUserData({
    required this.bookmarkedIds,
    required this.progressByProcedure,
    required this.recentSearches,
    this.lastProcedureId,
  });
}

class AuthApiService {
  final http.Client _client;
  static const _timeout = Duration(seconds: 8);

  AuthApiService({http.Client? client}) : _client = client ?? http.Client();

  String _normalizeBaseUrl(String baseUrl) {
    final trimmed = baseUrl.trim();
    final url =
        trimmed.isEmpty ? AppConstants.defaultApiBaseUrl : trimmed;
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  Uri _uri(String baseUrl, String path) =>
      Uri.parse('${_normalizeBaseUrl(baseUrl)}$path');

  Map<String, String> _headers({String? token}) => {
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Map<String, dynamic> _decodeJson(http.Response res) {
    if (res.body.isEmpty) return const {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return const {};
    } catch (_) {
      return const {};
    }
  }

  Future<bool> checkHealth(String baseUrl) async {
    try {
      final res = await _client
          .get(_uri(baseUrl, '/api/health'), headers: _headers())
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return false;
      final body = _decodeJson(res);
      return body['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  Future<AuthSessionResponse> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    final res = await _send(
      () => _client.post(
        _uri(baseUrl, '/api/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
        }),
      ),
    );

    final body = _decodeJson(res);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return AuthSessionResponse(
        token: body['token'] as String? ?? '',
        user: UserAccount.fromJson(
          body['user'] as Map<String, dynamic>? ?? const {},
        ),
      );
    }

    throw ApiException(
      body['error'] as String? ?? 'Invalid email or password.',
      statusCode: res.statusCode,
    );
  }

  Future<AuthSessionResponse> register({
    required String baseUrl,
    required String fullName,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    final res = await _send(
      () => _client.post(
        _uri(baseUrl, '/api/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'fullName': fullName.trim(),
          'email': email.trim(),
          'mobileNumber': mobileNumber.trim(),
          'password': password,
        }),
      ),
    );

    final body = _decodeJson(res);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return AuthSessionResponse(
        token: body['token'] as String? ?? '',
        user: UserAccount.fromJson(
          body['user'] as Map<String, dynamic>? ?? const {},
        ),
      );
    }

    throw ApiException(
      body['error'] as String? ?? 'Could not create account.',
      statusCode: res.statusCode,
    );
  }

  Future<UserAccount> fetchMe({
    required String baseUrl,
    required String token,
  }) async {
    final res = await _send(
      () => _client.get(
        _uri(baseUrl, '/api/auth/me'),
        headers: _headers(token: token),
      ),
    );

    final body = _decodeJson(res);
    if (res.statusCode == 200) {
      return UserAccount.fromJson(
        body['user'] as Map<String, dynamic>? ?? const {},
      );
    }

    throw ApiException(
      body['error'] as String? ?? 'Session expired.',
      statusCode: res.statusCode,
    );
  }

  Future<void> logout({
    required String baseUrl,
    required String token,
  }) async {
    try {
      await _client
          .post(
            _uri(baseUrl, '/api/auth/logout'),
            headers: _headers(token: token),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // Allow local sign-out even if server is offline.
    }
  }

  Future<ForgotPasswordResponse> requestPasswordReset({
    required String baseUrl,
    required String email,
  }) async {
    final res = await _send(
      () => _client.post(
        _uri(baseUrl, '/api/auth/forgot-password'),
        headers: _headers(),
        body: jsonEncode({'email': email.trim()}),
      ),
    );

    final body = _decodeJson(res);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ForgotPasswordResponse(
        accountFound: body['accountFound'] as bool? ?? false,
        message: body['message'] as String? ?? 'Reset request submitted.',
        devResetCode: body['devResetCode'] as String?,
      );
    }

    throw ApiException(
      body['error'] as String? ?? 'Could not request password reset.',
      statusCode: res.statusCode,
    );
  }

  Future<String> resetPassword({
    required String baseUrl,
    required String email,
    required String resetCode,
    required String newPassword,
  }) async {
    final res = await _send(
      () => _client.post(
        _uri(baseUrl, '/api/auth/reset-password'),
        headers: _headers(),
        body: jsonEncode({
          'email': email.trim(),
          'resetCode': resetCode.trim(),
          'newPassword': newPassword,
        }),
      ),
    );

    final body = _decodeJson(res);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body['message'] as String? ?? 'Password updated successfully.';
    }

    throw ApiException(
      body['error'] as String? ?? 'Could not reset password.',
      statusCode: res.statusCode,
    );
  }

  Future<RemoteUserData?> fetchUserData({
    required String baseUrl,
    required String token,
  }) async {
    try {
      final res = await _client
          .get(
            _uri(baseUrl, '/api/user/data'),
            headers: _headers(token: token),
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return null;

      final body = _decodeJson(res);
      final data = body['data'] as Map<String, dynamic>? ?? const {};
      final rawProgress =
          data['progressByProcedure'] as Map<String, dynamic>? ?? const {};
      final progressMap = <String, ProcedureProgress>{};
      rawProgress.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          progressMap[key] = ProcedureProgress.fromJson(value);
        }
      });

      return RemoteUserData(
        bookmarkedIds: (data['bookmarkedIds'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toSet(),
        progressByProcedure: progressMap,
        recentSearches: (data['recentSearches'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        lastProcedureId: data['lastProcedureId'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUserData({
    required String baseUrl,
    required String token,
    required UserPreferences state,
  }) async {
    try {
      await _client
          .put(
            _uri(baseUrl, '/api/user/data'),
            headers: _headers(token: token),
            body: jsonEncode({
              'bookmarkedIds': state.bookmarkedIds.toList(),
              'progressByProcedure': state.progressByProcedure.map(
                (key, value) => MapEntry(key, value.toJson()),
              ),
              'recentSearches': state.recentSearches,
              'lastProcedureId': state.lastProcedureId,
            }),
          )
          .timeout(_timeout);
    } catch (_) {
      // Keep offline changes saved locally even when backend sync is unreachable.
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        'Backend server timed out. Make sure node server.js is running and your phone is on the same Wi-Fi.',
      );
    } catch (_) {
      throw const ApiException(
        'Cannot reach the Urbania backend server. Check that it is running and verify the Server URL.',
      );
    }
  }
}
