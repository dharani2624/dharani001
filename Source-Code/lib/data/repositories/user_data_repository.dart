import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user_data.dart';

class UserDataRepository {
  static const _kOnboarding = 'urbania_onboarding_done';
  static const _kThemeMode = 'urbania_theme_mode';
  static const _kTextScale = 'urbania_text_scale';
  static const _kLastProcedure = 'urbania_last_procedure';
  static const _kBookmarks = 'urbania_bookmarks';
  static const _kRecentSearches = 'urbania_recent_searches';
  static const _kProgress = 'urbania_progress_map';

  Future<UserPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();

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
        // Gracefully recover if stored JSON is malformed.
        progressMap = {};
      }
    }

    return UserPreferences(
      onboardingComplete: prefs.getBool(_kOnboarding) ?? false,
      themeMode: themeMode,
      textScale: (prefs.getDouble(_kTextScale) ?? 1.0).clamp(0.9, 1.3),
      lastProcedureId: prefs.getString(_kLastProcedure),
      bookmarkedIds: (prefs.getStringList(_kBookmarks) ?? const []).toSet(),
      recentSearches: prefs.getStringList(_kRecentSearches) ?? const [],
      progressByProcedure: progressMap,
    );
  }

  Future<void> save(UserPreferences state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboarding, state.onboardingComplete);
    await prefs.setString(_kThemeMode, state.themeMode.name);
    await prefs.setDouble(_kTextScale, state.textScale);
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
  }
}
