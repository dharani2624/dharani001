import 'package:material_ui/material_ui.dart';
import '../core/constants/app_constants.dart';
import '../data/repositories/municipality_repository.dart';
import '../data/repositories/user_data_repository.dart';
import '../data/services/auth_api_service.dart';
import '../models/office.dart';
import '../models/procedure.dart';
import '../models/reference_models.dart';
import '../models/service_category.dart';
import '../models/user_data.dart';

class SearchHit {
  final String type; // Procedure, Office, FAQ, Form, Emergency
  final String title;
  final String subtitle;
  final String? procedureId;
  final int score;

  const SearchHit({
    required this.type,
    required this.title,
    required this.subtitle,
    this.procedureId,
    required this.score,
  });
}

class UrbaniaController extends ChangeNotifier {
  final MunicipalityRepository _municipalityRepo;
  final UserDataRepository _userDataRepo;
  final AuthApiService _authApi;

  UrbaniaController({
    MunicipalityRepository? municipalityRepo,
    UserDataRepository? userDataRepo,
    AuthApiService? authApi,
  })  : _municipalityRepo = municipalityRepo ?? const MunicipalityRepository(),
        _userDataRepo = userDataRepo ?? UserDataRepository(),
        _authApi = authApi ?? AuthApiService();

  bool _isLoading = true;
  String? _loadError;
  int _selectedTabIndex = 0;

  List<ServiceCategory> _categories = const [];
  List<Procedure> _procedures = const [];
  List<MunicipalOffice> _offices = const [];
  ReferenceBundle _reference = const ReferenceBundle(
    faqs: [],
    forms: [],
    holidays: [],
    emergencyContacts: [],
  );

  UserPreferences _prefs = const UserPreferences();

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  int get selectedTabIndex => _selectedTabIndex;

  List<ServiceCategory> get categories => _categories;
  List<Procedure> get procedures => _procedures;
  List<MunicipalOffice> get offices => _offices;
  ReferenceBundle get reference => _reference;
  UserPreferences get prefs => _prefs;

  // Sidebar section indices:
  // 0 Home, 1 Guides, 2 Quiz, 3 Templates, 4 SLAs & Fees,
  // 5 Reference, 6 Saved Items, 7 Settings
  static const int tabHome = 0;
  static const int tabGuides = 1;
  static const int tabQuiz = 2;
  static const int tabTemplates = 3;
  static const int tabSlasFees = 4;
  static const int tabReference = 5;
  static const int tabSaved = 6;
  static const int tabSettings = 7;

  bool get isAuthenticated => _prefs.isAuthenticated;
  bool get rememberMe => _prefs.rememberMe;
  String get apiBaseUrl => _prefs.apiBaseUrl.trim().isEmpty
      ? AppConstants.defaultApiBaseUrl
      : _prefs.apiBaseUrl.trim();

  UserAccount? get currentUser => _prefs.activeUser;

  ThemeMode get themeMode => _prefs.themeMode;
  double get textScale => _prefs.textScale;
  bool get onboardingComplete => _prefs.onboardingComplete;
  Set<String> get bookmarkedIds => _prefs.bookmarkedIds;
  List<String> get recentSearches => _prefs.recentSearches;

  Future<void> initialize() async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final data = await _municipalityRepo.loadAll();
      UserPreferences userPrefs;
      try {
        userPrefs = await _userDataRepo.load();
      } catch (_) {
        userPrefs = const UserPreferences(
          apiBaseUrl: AppConstants.defaultApiBaseUrl,
        );
      }

      // Verify saved session token against backend when available.
      if (userPrefs.isAuthenticated &&
          userPrefs.authToken != null &&
          userPrefs.authToken!.isNotEmpty) {
        final baseUrl = userPrefs.apiBaseUrl.isEmpty
            ? AppConstants.defaultApiBaseUrl
            : userPrefs.apiBaseUrl;
        try {
          final verifiedUser = await _authApi.fetchMe(
            baseUrl: baseUrl,
            token: userPrefs.authToken!,
          );
          userPrefs = userPrefs.copyWith(activeUser: verifiedUser);
          final remote = await _authApi.fetchUserData(
            baseUrl: baseUrl,
            token: userPrefs.authToken!,
          );
          if (remote != null) {
            userPrefs = userPrefs.copyWith(
              bookmarkedIds: remote.bookmarkedIds,
              progressByProcedure: remote.progressByProcedure,
              recentSearches: remote.recentSearches,
              lastProcedureId: remote.lastProcedureId,
            );
          }
        } on ApiException catch (e) {
          if (e.statusCode == 401) {
            userPrefs = userPrefs.copyWith(
              isAuthenticated: false,
              rememberMe: false,
              clearAuthToken: true,
              clearActiveUser: true,
            );
          }
        } catch (_) {
          // Keep cached remembered session when server is temporarily offline.
        }
      }

      _categories = data.categories;
      _procedures = data.procedures;
      _offices = data.offices;
      _reference = data.reference;
      _prefs = userPrefs;
    } catch (e) {
      _loadError = 'Could not load offline municipality guide data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Exposed for unit/widget tests to seed controller directly without IO.
  @visibleForTesting
  void seedForTest({
    required List<ServiceCategory> categories,
    required List<Procedure> procedures,
    List<MunicipalOffice> offices = const [],
    ReferenceBundle? reference,
    UserPreferences? prefs,
  }) {
    _categories = categories;
    _procedures = procedures;
    _offices = offices;
    _reference = reference ??
        const ReferenceBundle(
          faqs: [],
          forms: [],
          holidays: [],
          emergencyContacts: [],
        );
    _prefs = prefs ??
        const UserPreferences(
          onboardingComplete: true,
          isAuthenticated: true,
          authToken: 'test-token',
          apiBaseUrl: AppConstants.defaultApiBaseUrl,
          activeUser: UserAccount(
            id: 'test-user',
            fullName: 'Urbania Resident',
            email: 'demo@urbania.app',
            mobileNumber: '+15550101234',
          ),
        );
    _isLoading = false;
    _loadError = null;
    notifyListeners();
  }

  void setTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  ServiceCategory? categoryById(String id) {
    for (final cat in _categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  Procedure? procedureById(String id) {
    for (final proc in _procedures) {
      if (proc.id == id) return proc;
    }
    return null;
  }

  int procedureCountForCategory(String categoryId) {
    return _procedures.where((p) => p.categoryId == categoryId).length;
  }

  List<Procedure> get popularProcedures =>
      _procedures.where((p) => p.isPopular).toList();

  ProcedureProgress progressFor(String procedureId) {
    return _prefs.progressByProcedure[procedureId] ?? const ProcedureProgress();
  }

  bool isBookmarked(String procedureId) =>
      _prefs.bookmarkedIds.contains(procedureId);

  double stepCompletionRatio(Procedure procedure) {
    if (procedure.steps.isEmpty) return 0;
    final done = progressFor(procedure.id).completedStepIds.length;
    return (done / procedure.steps.length).clamp(0.0, 1.0);
  }

  double docCompletionRatio(Procedure procedure) {
    if (procedure.documents.isEmpty) return 0;
    final checked = progressFor(procedure.id).checkedDocumentIds.length;
    return (checked / procedure.documents.length).clamp(0.0, 1.0);
  }

  Procedure? get lastActiveProcedure {
    final lastId = _prefs.lastProcedureId;
    if (lastId != null) {
      final p = procedureById(lastId);
      if (p != null) return p;
    }
    final inProgress = inProgressProcedures;
    return inProgress.isNotEmpty ? inProgress.first : null;
  }

  List<Procedure> get inProgressProcedures {
    return _procedures.where((p) {
      final prog = progressFor(p.id);
      return prog.hasAnyActivity && !prog.isMarkedComplete;
    }).toList();
  }

  List<Procedure> get completedProcedures {
    return _procedures.where((p) {
      final prog = progressFor(p.id);
      return prog.isMarkedComplete;
    }).toList();
  }

  List<Procedure> get bookmarkedProcedures {
    return _procedures
        .where((p) => _prefs.bookmarkedIds.contains(p.id))
        .toList();
  }

  List<MapEntry<Procedure, DateTime>> get upcomingReminders {
    final items = <MapEntry<Procedure, DateTime>>[];
    for (final proc in _procedures) {
      final date = progressFor(proc.id).reminderDate;
      if (date != null) {
        items.add(MapEntry(proc, date));
      }
    }
    items.sort((a, b) => a.value.compareTo(b.value));
    return items;
  }

  Future<void> _persist({bool syncRemote = false}) async {
    try {
      await _userDataRepo.save(_prefs);
    } catch (_) {
      // Keep UI responsive even if local storage plugin is unavailable.
    }
    if (syncRemote &&
        _prefs.isAuthenticated &&
        _prefs.authToken != null &&
        _prefs.authToken!.isNotEmpty) {
      await _authApi.saveUserData(
        baseUrl: apiBaseUrl,
        token: _prefs.authToken!,
        state: _prefs,
      );
    }
  }

  Future<void> completeOnboarding() async {
    _prefs = _prefs.copyWith(onboardingComplete: true);
    notifyListeners();
    await _persist();
  }

  Future<void> replayOnboarding() async {
    _prefs = _prefs.copyWith(onboardingComplete: false);
    notifyListeners();
    await _persist();
  }

  Future<bool> checkBackendHealth([String? overrideUrl]) {
    return _authApi.checkHealth(overrideUrl ?? apiBaseUrl);
  }

  Future<void> setApiBaseUrl(String newUrl) async {
    final clean = newUrl.trim();
    _prefs = _prefs.copyWith(
      apiBaseUrl: clean.isEmpty ? AppConstants.defaultApiBaseUrl : clean,
    );
    notifyListeners();
    await _persist();
  }

  /// Signs in through the Urbania backend API.
  /// Returns null on success, or a friendly error message.
  Future<String?> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final session = await _authApi.login(
        baseUrl: apiBaseUrl,
        email: email,
        password: password,
      );

      final remote = await _authApi.fetchUserData(
        baseUrl: apiBaseUrl,
        token: session.token,
      );

      _selectedTabIndex = tabHome;
      _prefs = _prefs.copyWith(
        isAuthenticated: true,
        rememberMe: rememberMe,
        authToken: session.token,
        activeUser: session.user,
        onboardingComplete: true,
        bookmarkedIds: remote?.bookmarkedIds,
        progressByProcedure: remote?.progressByProcedure,
        recentSearches: remote?.recentSearches,
        lastProcedureId: remote?.lastProcedureId,
      );
      notifyListeners();
      await _persist();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to sign in right now. Please try again.';
    }
  }

  /// Registers a new account on the Urbania backend API.
  /// Returns null on success, or a friendly error message.
  Future<String?> register({
    required String fullName,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    try {
      final session = await _authApi.register(
        baseUrl: apiBaseUrl,
        fullName: fullName,
        email: email,
        mobileNumber: mobileNumber,
        password: password,
      );

      _selectedTabIndex = tabHome;
      _prefs = _prefs.copyWith(
        isAuthenticated: true,
        rememberMe: true,
        authToken: session.token,
        activeUser: session.user,
        onboardingComplete: true,
      );
      notifyListeners();
      await _persist();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to create account right now. Please try again.';
    }
  }

  /// Requests a single-use 6-digit password reset code from the backend.
  Future<ForgotPasswordResponse> requestPasswordReset(String email) {
    return _authApi.requestPasswordReset(
      baseUrl: apiBaseUrl,
      email: email,
    );
  }

  /// Verifies the reset code and updates the user's password hash on backend.
  Future<String?> resetPasswordWithCode({
    required String email,
    required String resetCode,
    required String newPassword,
  }) async {
    try {
      await _authApi.resetPassword(
        baseUrl: apiBaseUrl,
        email: email,
        resetCode: resetCode,
        newPassword: newPassword,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to reset password right now. Please try again.';
    }
  }

  Future<void> logout() async {
    final token = _prefs.authToken;
    if (token != null && token.isNotEmpty) {
      await _authApi.logout(baseUrl: apiBaseUrl, token: token);
    }
    _selectedTabIndex = tabHome;
    _prefs = _prefs.copyWith(
      isAuthenticated: false,
      rememberMe: false,
      clearAuthToken: true,
      clearActiveUser: true,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _prefs = _prefs.copyWith(themeMode: mode);
    notifyListeners();
    await _persist();
  }

  Future<void> setTextScale(double scale) async {
    _prefs = _prefs.copyWith(textScale: scale.clamp(0.9, 1.3));
    notifyListeners();
    await _persist();
  }

  Future<void> markProcedureOpened(String procedureId) async {
    _prefs = _prefs.copyWith(lastProcedureId: procedureId);
    notifyListeners();
    await _persist();
  }

  Future<void> toggleBookmark(String procedureId) async {
    final updated = Set<String>.from(_prefs.bookmarkedIds);
    if (updated.contains(procedureId)) {
      updated.remove(procedureId);
    } else {
      updated.add(procedureId);
    }
    _prefs = _prefs.copyWith(bookmarkedIds: updated);
    notifyListeners();
    await _persist(syncRemote: true);
  }

  Future<void> toggleStep(String procedureId, String stepId) async {
    final current = progressFor(procedureId);
    final updatedSteps = Set<String>.from(current.completedStepIds);
    if (updatedSteps.contains(stepId)) {
      updatedSteps.remove(stepId);
    } else {
      updatedSteps.add(stepId);
    }
    final map = Map<String, ProcedureProgress>.from(_prefs.progressByProcedure);
    map[procedureId] = current.copyWith(
      completedStepIds: updatedSteps,
      lastUpdated: DateTime.now(),
    );
    _prefs = _prefs.copyWith(
      lastProcedureId: procedureId,
      progressByProcedure: map,
    );
    notifyListeners();
    await _persist(syncRemote: true);
  }

  Future<void> toggleDocument(String procedureId, String docId) async {
    final current = progressFor(procedureId);
    final updatedDocs = Set<String>.from(current.checkedDocumentIds);
    if (updatedDocs.contains(docId)) {
      updatedDocs.remove(docId);
    } else {
      updatedDocs.add(docId);
    }
    final map = Map<String, ProcedureProgress>.from(_prefs.progressByProcedure);
    map[procedureId] = current.copyWith(
      checkedDocumentIds: updatedDocs,
      lastUpdated: DateTime.now(),
    );
    _prefs = _prefs.copyWith(
      lastProcedureId: procedureId,
      progressByProcedure: map,
    );
    notifyListeners();
    await _persist(syncRemote: true);
  }

  Future<void> toggleMarkedComplete(String procedureId) async {
    final current = progressFor(procedureId);
    final map = Map<String, ProcedureProgress>.from(_prefs.progressByProcedure);
    map[procedureId] = current.copyWith(
      isMarkedComplete: !current.isMarkedComplete,
      lastUpdated: DateTime.now(),
    );
    _prefs = _prefs.copyWith(progressByProcedure: map);
    notifyListeners();
    await _persist(syncRemote: true);
  }

  Future<void> saveNote(String procedureId, String note) async {
    final current = progressFor(procedureId);
    final map = Map<String, ProcedureProgress>.from(_prefs.progressByProcedure);
    map[procedureId] = current.copyWith(
      note: note.trim(),
      lastUpdated: DateTime.now(),
    );
    _prefs = _prefs.copyWith(
      lastProcedureId: procedureId,
      progressByProcedure: map,
    );
    notifyListeners();
    await _persist(syncRemote: true);
  }

  Future<void> setReminder(String procedureId, DateTime? date) async {
    final current = progressFor(procedureId);
    final map = Map<String, ProcedureProgress>.from(_prefs.progressByProcedure);
    map[procedureId] = current.copyWith(
      reminderDate: date,
      clearReminder: date == null,
      lastUpdated: DateTime.now(),
    );
    _prefs = _prefs.copyWith(progressByProcedure: map);
    notifyListeners();
    await _persist(syncRemote: true);
  }

  Future<void> resetProcedureProgress(String procedureId) async {
    final map = Map<String, ProcedureProgress>.from(_prefs.progressByProcedure);
    map.remove(procedureId);
    _prefs = _prefs.copyWith(
      progressByProcedure: map,
      clearLastProcedure: _prefs.lastProcedureId == procedureId,
    );
    notifyListeners();
    await _persist(syncRemote: true);
  }

  Future<void> addRecentSearch(String query) async {
    final clean = query.trim();
    if (clean.length < 2) return;
    final list = List<String>.from(_prefs.recentSearches)
      ..removeWhere((item) => item.toLowerCase() == clean.toLowerCase());
    list.insert(0, clean);
    if (list.length > 8) list.removeLast();
    _prefs = _prefs.copyWith(recentSearches: list);
    notifyListeners();
    await _persist();
  }

  Future<void> removeRecentSearch(String query) async {
    final list = List<String>.from(_prefs.recentSearches)..remove(query);
    _prefs = _prefs.copyWith(recentSearches: list);
    notifyListeners();
    await _persist();
  }

  Future<void> clearRecentSearches() async {
    _prefs = _prefs.copyWith(recentSearches: const []);
    notifyListeners();
    await _persist();
  }

  Future<void> clearAllProgress() async {
    _prefs = _prefs.copyWith(
      progressByProcedure: const {},
      clearLastProcedure: true,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> clearAllNotes() async {
    final map = _prefs.progressByProcedure.map(
      (k, v) => MapEntry(k, v.copyWith(note: '')),
    );
    _prefs = _prefs.copyWith(progressByProcedure: map);
    notifyListeners();
    await _persist();
  }

  List<SearchHit> searchAll(String rawQuery, {String? filterType}) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return const [];

    final hits = <SearchHit>[];

    void addIfAllowed(SearchHit hit) {
      if (filterType != null && filterType != 'All' && hit.type != filterType) {
        return;
      }
      hits.add(hit);
    }

    for (final proc in _procedures) {
      var score = 0;
      if (proc.title.toLowerCase().contains(query)) score += 10;
      if (proc.department.toLowerCase().contains(query)) score += 5;
      if (proc.summary.toLowerCase().contains(query)) score += 4;
      if (proc.keywords.any((k) => k.toLowerCase().contains(query))) score += 8;
      if (proc.documents.any((d) => d.name.toLowerCase().contains(query))) {
        score += 4;
      }
      if (proc.steps.any((s) =>
          s.title.toLowerCase().contains(query) ||
          s.description.toLowerCase().contains(query))) {
        score += 3;
      }
      if (score > 0) {
        addIfAllowed(
          SearchHit(
            type: 'Procedure',
            title: proc.title,
            subtitle: '${proc.department} • ${proc.timelineLabel}',
            procedureId: proc.id,
            score: score,
          ),
        );
      }
    }

    for (final office in _offices) {
      final hay = '${office.name} ${office.zone} ${office.address} ${office.services.join(' ')}'
          .toLowerCase();
      if (hay.contains(query)) {
        addIfAllowed(
          SearchHit(
            type: 'Office',
            title: office.name,
            subtitle: '${office.zone} • ${office.hoursLabel}',
            score: office.name.toLowerCase().contains(query) ? 8 : 4,
          ),
        );
      }
    }

    for (final faq in _reference.faqs) {
      if (faq.question.toLowerCase().contains(query) ||
          faq.answer.toLowerCase().contains(query) ||
          faq.topic.toLowerCase().contains(query)) {
        addIfAllowed(
          SearchHit(
            type: 'FAQ',
            title: faq.question,
            subtitle: faq.answer,
            score: faq.question.toLowerCase().contains(query) ? 7 : 3,
          ),
        );
      }
    }

    for (final form in _reference.forms) {
      final hay = '${form.code} ${form.title} ${form.department} ${form.purpose}'
          .toLowerCase();
      if (hay.contains(query)) {
        addIfAllowed(
          SearchHit(
            type: 'Form',
            title: '${form.code} — ${form.title}',
            subtitle: form.purpose,
            score: form.code.toLowerCase().contains(query) ? 9 : 4,
          ),
        );
      }
    }

    for (final contact in _reference.emergencyContacts) {
      final hay = '${contact.title} ${contact.number} ${contact.description} ${contact.category}'
          .toLowerCase();
      if (hay.contains(query)) {
        addIfAllowed(
          SearchHit(
            type: 'Emergency',
            title: '${contact.title} (${contact.number})',
            subtitle: contact.description,
            score: contact.title.toLowerCase().contains(query) ? 9 : 5,
          ),
        );
      }
    }

    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits;
  }
}
