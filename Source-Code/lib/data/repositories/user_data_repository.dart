import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../models/user_data.dart';

class UserDataRepository {
  static const _kOnboarding = 'urbania_onboarding_done';
  static const _kThemeMode = 'urbania_theme_mode';
  static const _kTextScale = 'urbania_text_scale';
  static const _kLastProcedure = 'urbania_last_procedure';
  static const _kBookmarks = 'urbania_bookmarks';
  static const _kRecentSearches = 'urbania_recent_searches';
  static const _kProgress = 'urbania_progress_map';
  static const _kRememberMe = 'urbania_remember_me';
  static const _kAuthToken = 'urbania_auth_token';
  static const _kActiveUser = 'urbania_active_user';
  static const _kApiBaseUrl = 'urbania_api_base_url';

  Future<UserPreferences> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return const UserPreferences(apiBaseUrl: AppConstants.defaultApiBaseUrl);
    }

    final themeName = prefs.getString(_kThemeMode) ?? ThemeMode.system.name;
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == themeName,
      orElse: () => ThemeMode.system,
    );

    Map<String, ProcedureProgress> progressMap = {};
    final rawProgress = prefs.getString(_kProgress);
    if (rawProgress != null && rawProgress.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProgress) as Map<String, dynamic>;
        progressMap = decoded.map(
          (key, value) => MapEntry(
            key,
            ProcedureProgress.fromJson(value as Map<String, dynamic>),
          ),
        );
      } catch (_) {
        progressMap = {};
      }
    }

    final rememberMe = prefs.getBool(_kRememberMe) ?? false;
    final authToken = rememberMe ? prefs.getString(_kAuthToken) : null;
    UserAccount? activeUser;
    if (rememberMe && authToken != null && authToken.isNotEmpty) {
      final rawUser = prefs.getString(_kActiveUser);
      if (rawUser != null && rawUser.isNotEmpty) {
        try {
          activeUser = UserAccount.fromJson(
            jsonDecode(rawUser) as Map<String, dynamic>,
          );
        } catch (_) {
          activeUser = null;
        }
      }
    }

    final savedUrl = prefs.getString(_kApiBaseUrl);
    final apiBaseUrl = (savedUrl != null && savedUrl.trim().isNotEmpty)
        ? savedUrl.trim()
        : AppConstants.defaultApiBaseUrl;

    return UserPreferences(
      onboardingComplete: prefs.getBool(_kOnboarding) ?? false,
      themeMode: themeMode,
      textScale: (prefs.getDouble(_kTextScale) ?? 1.0).clamp(0.9, 1.3),
      lastProcedureId: prefs.getString(_kLastProcedure),
      bookmarkedIds: (prefs.getStringList(_kBookmarks) ?? const []).toSet(),
      recentSearches: prefs.getStringList(_kRecentSearches) ?? const [],
      progressByProcedure: progressMap,
      isAuthenticated: authToken != null && authToken.isNotEmpty,
      rememberMe: rememberMe,
      authToken: authToken,
      activeUser: activeUser,
      apiBaseUrl: apiBaseUrl,
    );
  }

  Future<void> save(UserPreferences state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboarding, state.onboardingComplete);
    await prefs.setString(_kThemeMode, state.themeMode.name);
    await prefs.setDouble(_kTextScale, state.textScale);
    await prefs.setString(
      _kApiBaseUrl,
      state.apiBaseUrl.trim().isEmpty
          ? AppConstants.defaultApiBaseUrl
          : state.apiBaseUrl.trim(),
    );

    if (state.lastProcedureId != null) {
      await prefs.setString(_kLastProcedure, state.lastProcedureId!);
    } else {
      await prefs.remove(_kLastProcedure);
    }
    await prefs.setStringList(_kBookmarks, state.bookmarkedIds.toList());
    await prefs.setStringList(_kRecentSearches, state.recentSearches);

    final serialized = state.progressByProcedure.map(
      (key, value) => MapEntry(key, value.toJson()),
    );
    await prefs.setString(_kProgress, jsonEncode(serialized));

    final persistSession = state.isAuthenticated &&
        state.rememberMe &&
        state.authToken != null &&
        state.authToken!.isNotEmpty;

    await prefs.setBool(_kRememberMe, persistSession);
    if (persistSession) {
      await prefs.setString(_kAuthToken, state.authToken!);
      if (state.activeUser != null) {
        await prefs.setString(
          _kActiveUser,
          jsonEncode(state.activeUser!.toJson()),
        );
      }
    } else {
      await prefs.remove(_kAuthToken);
      await prefs.remove(_kActiveUser);
    }
  }
}
