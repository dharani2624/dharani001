import 'package:material_ui/material_ui.dart';

class UserAccount {
  final String id;
  final String fullName;
  final String email;
  final String mobileNumber;

  const UserAccount({
    this.id = '',
    required this.fullName,
    required this.email,
    required this.mobileNumber,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'mobileNumber': mobileNumber,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? 'Citizen User',
      email: json['email'] as String? ?? '',
      mobileNumber: json['mobileNumber'] as String? ?? '',
    );
  }
}

class ProcedureProgress {
  final Set<String> completedStepIds;
  final Set<String> checkedDocumentIds;
  final bool isMarkedComplete;
  final String note;
  final DateTime? reminderDate;
  final DateTime? lastUpdated;

  const ProcedureProgress({
    this.completedStepIds = const {},
    this.checkedDocumentIds = const {},
    this.isMarkedComplete = false,
    this.note = '',
    this.reminderDate,
    this.lastUpdated,
  });

  bool get hasAnyActivity =>
      completedStepIds.isNotEmpty ||
      checkedDocumentIds.isNotEmpty ||
      isMarkedComplete ||
      note.trim().isNotEmpty ||
      reminderDate != null;

  ProcedureProgress copyWith({
    Set<String>? completedStepIds,
    Set<String>? checkedDocumentIds,
    bool? isMarkedComplete,
    String? note,
    DateTime? reminderDate,
    bool clearReminder = false,
    DateTime? lastUpdated,
  }) {
    return ProcedureProgress(
      completedStepIds: completedStepIds ?? Set.from(this.completedStepIds),
      checkedDocumentIds:
          checkedDocumentIds ?? Set.from(this.checkedDocumentIds),
      isMarkedComplete: isMarkedComplete ?? this.isMarkedComplete,
      note: note ?? this.note,
      reminderDate: clearReminder ? null : (reminderDate ?? this.reminderDate),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() => {
        'completedStepIds': completedStepIds.toList(),
        'checkedDocumentIds': checkedDocumentIds.toList(),
        'isMarkedComplete': isMarkedComplete,
        'note': note,
        'reminderDate': reminderDate?.toIso8601String(),
        'lastUpdated': lastUpdated?.toIso8601String(),
      };

  factory ProcedureProgress.fromJson(Map<String, dynamic> json) {
    return ProcedureProgress(
      completedStepIds: (json['completedStepIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      checkedDocumentIds: (json['checkedDocumentIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      isMarkedComplete: json['isMarkedComplete'] as bool? ?? false,
      note: json['note'] as String? ?? '',
      reminderDate: json['reminderDate'] != null
          ? DateTime.tryParse(json['reminderDate'].toString())
          : null,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.tryParse(json['lastUpdated'].toString())
          : null,
    );
  }
}

class UserPreferences {
  final bool onboardingComplete;
  final ThemeMode themeMode;
  final double textScale;
  final String? lastProcedureId;
  final Set<String> bookmarkedIds;
  final List<String> recentSearches;
  final Map<String, ProcedureProgress> progressByProcedure;
  final bool isAuthenticated;
  final bool rememberMe;
  final String? authToken;
  final UserAccount? activeUser;
  final String apiBaseUrl;

  const UserPreferences({
    this.onboardingComplete = false,
    this.themeMode = ThemeMode.system,
    this.textScale = 1.0,
    this.lastProcedureId,
    this.bookmarkedIds = const {},
    this.recentSearches = const [],
    this.progressByProcedure = const {},
    this.isAuthenticated = false,
    this.rememberMe = false,
    this.authToken,
    this.activeUser,
    this.apiBaseUrl = '',
  });

  UserPreferences copyWith({
    bool? onboardingComplete,
    ThemeMode? themeMode,
    double? textScale,
    String? lastProcedureId,
    bool clearLastProcedure = false,
    Set<String>? bookmarkedIds,
    List<String>? recentSearches,
    Map<String, ProcedureProgress>? progressByProcedure,
    bool? isAuthenticated,
    bool? rememberMe,
    String? authToken,
    bool clearAuthToken = false,
    UserAccount? activeUser,
    bool clearActiveUser = false,
    String? apiBaseUrl,
  }) {
    return UserPreferences(
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      themeMode: themeMode ?? this.themeMode,
      textScale: textScale ?? this.textScale,
      lastProcedureId: clearLastProcedure
          ? null
          : (lastProcedureId ?? this.lastProcedureId),
      bookmarkedIds: bookmarkedIds ?? Set.from(this.bookmarkedIds),
      recentSearches: recentSearches ?? List.from(this.recentSearches),
      progressByProcedure:
          progressByProcedure ?? Map.from(this.progressByProcedure),
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      rememberMe: rememberMe ?? this.rememberMe,
      authToken: clearAuthToken ? null : (authToken ?? this.authToken),
      activeUser: clearActiveUser ? null : (activeUser ?? this.activeUser),
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
    );
  }
}
