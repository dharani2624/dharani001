import 'package:flutter/material.dart';
import '../data/repositories/municipality_repository.dart';
import '../data/repositories/user_data_repository.dart';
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

  UrbaniaController({
    MunicipalityRepository? municipalityRepo,
    UserDataRepository? userDataRepo,
  })  : _municipalityRepo = municipalityRepo ?? const MunicipalityRepository(),
        _userDataRepo = userDataRepo ?? UserDataRepository();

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
      final userPrefs = await _userDataRepo.load();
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
    _prefs = prefs ?? const UserPreferences(onboardingComplete: true);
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

  Future<void> _persist() async {
    try {
      await _userDataRepo.save(_prefs);
    } catch (_) {
      // Keep UI responsive even if local storage plugin is unavailable.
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
  }

  Future<void> resetProcedureProgress(String procedureId) async {
    final map = Map<String, ProcedureProgress>.from(_prefs.progressByProcedure);
    map.remove(procedureId);
    _prefs = _prefs.copyWith(
      progressByProcedure: map,
      clearLastProcedure: _prefs.lastProcedureId == procedureId,
    );
    notifyListeners();
    await _persist();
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
