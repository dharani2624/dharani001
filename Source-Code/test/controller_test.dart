import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbania/data/repositories/user_data_repository.dart';
import 'package:urbania/data/services/auth_api_service.dart';
import 'package:urbania/models/procedure.dart';
import 'package:urbania/models/service_category.dart';
import 'package:urbania/models/user_data.dart';
import 'package:urbania/providers/urbania_controller.dart';

class _FakeAuthApiService extends AuthApiService {
  final Map<String, ({UserAccount user, String password})> users = {
    'demo@urbania.app': (
      user: const UserAccount(
        id: 'u-demo',
        fullName: 'Urbania Resident',
        email: 'demo@urbania.app',
        mobileNumber: '+15550101234',
      ),
      password: 'Urbania123',
    ),
  };
  final Map<String, String> resetCodes = {};
  final Set<String> activeTokens = {};

  @override
  Future<bool> checkHealth(String baseUrl) async => true;

  @override
  Future<AuthSessionResponse> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    final record = users[key];
    if (record == null || record.password != password) {
      throw const ApiException(
        'Invalid email or password. Please check your credentials.',
        statusCode: 401,
      );
    }
    final token = 'tok-$key-${activeTokens.length}';
    activeTokens.add(token);
    return AuthSessionResponse(token: token, user: record.user);
  }

  @override
  Future<AuthSessionResponse> register({
    required String baseUrl,
    required String fullName,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    if (users.containsKey(key)) {
      throw const ApiException(
        'An account with this email already exists.',
        statusCode: 409,
      );
    }
    final user = UserAccount(
      id: 'u-${users.length + 1}',
      fullName: fullName.trim(),
      email: key,
      mobileNumber: mobileNumber.trim(),
    );
    users[key] = (user: user, password: password);
    final token = 'tok-$key-reg';
    activeTokens.add(token);
    return AuthSessionResponse(token: token, user: user);
  }

  @override
  Future<ForgotPasswordResponse> requestPasswordReset({
    required String baseUrl,
    required String email,
  }) async {
    final key = email.trim().toLowerCase();
    if (!users.containsKey(key)) {
      return const ForgotPasswordResponse(
        accountFound: false,
        message: 'If an account exists, a reset code was generated.',
      );
    }
    resetCodes[key] = '654321';
    return const ForgotPasswordResponse(
      accountFound: true,
      message: 'Reset code generated.',
      devResetCode: '654321',
    );
  }

  @override
  Future<String> resetPassword({
    required String baseUrl,
    required String email,
    required String resetCode,
    required String newPassword,
  }) async {
    final key = email.trim().toLowerCase();
    final record = users[key];
    if (record == null || resetCodes[key] != resetCode.trim()) {
      throw const ApiException('Invalid reset code.', statusCode: 400);
    }
    users[key] = (user: record.user, password: newPassword);
    resetCodes.remove(key);
    return 'Password updated.';
  }

  @override
  Future<void> logout({
    required String baseUrl,
    required String token,
  }) async {
    activeTokens.remove(token);
  }

  @override
  Future<RemoteUserData?> fetchUserData({
    required String baseUrl,
    required String token,
  }) async {
    return const RemoteUserData(
      bookmarkedIds: {},
      progressByProcedure: {},
      recentSearches: [],
    );
  }

  @override
  Future<void> saveUserData({
    required String baseUrl,
    required String token,
    required UserPreferences state,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  UrbaniaController makeSeededController({_FakeAuthApiService? api}) {
    final controller = UrbaniaController(authApi: api ?? _FakeAuthApiService());
    controller.seedForTest(
      categories: const [
        ServiceCategory(
          id: 'certificates',
          name: 'Certificates',
          shortName: 'Certificates',
          description: 'Vital records',
          iconKey: 'certificates',
          accentColorHex: 0xFF0F5C6E,
        ),
      ],
      procedures: const [
        Procedure(
          id: 'birth_certificate',
          categoryId: 'certificates',
          title: 'Birth Certificate',
          summary: 'Register newborn birth.',
          department: 'Vital Statistics',
          mode: 'Hybrid',
          estimatedDays: 5,
          timelineLabel: '3–7 days',
          feeSummary: 'Free',
          isFree: true,
          isPopular: true,
          isUrgent: false,
          validity: 'Lifetime',
          lastVerified: 'v1.0',
          eligibility: 'Parents',
          steps: [
            ProcedureStep(
              id: 's1',
              order: 1,
              title: 'Submit form',
              description: 'Use Form CR-01.',
              locationOrPortal: 'Portal',
            ),
            ProcedureStep(
              id: 's2',
              order: 2,
              title: 'Collect copy',
              description: 'Download PDF.',
              locationOrPortal: 'Portal',
            ),
          ],
          documents: [
            RequiredDocument(
              id: 'd1',
              name: 'Hospital slip',
              copyType: 'Original',
              isMandatory: true,
            ),
          ],
          feeBreakdown: [FeeItem(label: 'Registration', amount: 'Free')],
          commonMistakes: ['Spelling error'],
          keywords: ['birth', 'newborn'],
        ),
      ],
    );
    return controller;
  }

  test('tracks step progress, bookmarks, notes, and completion state', () async {
    final controller = makeSeededController();
    const procId = 'birth_certificate';
    final proc = controller.procedureById(procId)!;

    expect(controller.stepCompletionRatio(proc), 0);
    await controller.toggleStep(procId, 's1');
    expect(controller.stepCompletionRatio(proc), 0.5);
    expect(controller.inProgressProcedures.length, 1);

    await controller.toggleBookmark(procId);
    expect(controller.isBookmarked(procId), isTrue);
    expect(controller.bookmarkedProcedures.length, 1);

    await controller.saveNote(procId, 'Desk #4');
    expect(controller.progressFor(procId).note, 'Desk #4');

    await controller.toggleMarkedComplete(procId);
    expect(controller.completedProcedures.length, 1);
    expect(controller.inProgressProcedures, isEmpty);
  });

  test('search ranks matching procedure titles and respects theme mode', () async {
    final controller = makeSeededController();
    final hits = controller.searchAll('birth');
    expect(hits, isNotEmpty);
    expect(hits.first.procedureId, 'birth_certificate');

    await controller.setThemeMode(ThemeMode.dark);
    expect(controller.themeMode, ThemeMode.dark);
  });

  test('backend auth flow: login, register, password reset, logout', () async {
    final api = _FakeAuthApiService();
    final controller = makeSeededController(api: api);

    await controller.logout();
    expect(controller.isAuthenticated, isFalse);

    final badLogin = await controller.login(
      email: 'demo@urbania.app',
      password: 'wrong',
      rememberMe: false,
    );
    expect(badLogin, isNotNull);
    expect(controller.isAuthenticated, isFalse);

    final okLogin = await controller.login(
      email: 'demo@urbania.app',
      password: 'Urbania123',
      rememberMe: true,
    );
    expect(okLogin, isNull);
    expect(controller.isAuthenticated, isTrue);
    expect(controller.selectedTabIndex, UrbaniaController.tabHome);

    await controller.logout();
    expect(controller.isAuthenticated, isFalse);

    final regErr = await controller.register(
      fullName: 'Priya Nair',
      email: 'priya@example.com',
      mobileNumber: '9876543210',
      password: 'Password123',
    );
    expect(regErr, isNull);
    expect(controller.isAuthenticated, isTrue);
    expect(controller.currentUser?.fullName, 'Priya Nair');

    final forgot = await controller.requestPasswordReset('priya@example.com');
    expect(forgot.accountFound, isTrue);
    expect(forgot.devResetCode, '654321');

    final resetErr = await controller.resetPasswordWithCode(
      email: 'priya@example.com',
      resetCode: '654321',
      newPassword: 'NewPassword456',
    );
    expect(resetErr, isNull);

    await controller.logout();
    final oldPwErr = await controller.login(
      email: 'priya@example.com',
      password: 'Password123',
      rememberMe: false,
    );
    expect(oldPwErr, isNotNull);

    final newPwOk = await controller.login(
      email: 'priya@example.com',
      password: 'NewPassword456',
      rememberMe: false,
    );
    expect(newPwOk, isNull);
    expect(controller.isAuthenticated, isTrue);
    expect(controller.rememberMe, isFalse);
  });

  test('UserDataRepository persists auth token only when Remember Me is true',
      () async {
    final repo = UserDataRepository();
    const user = UserAccount(
      id: 'u1',
      fullName: 'Priya Nair',
      email: 'priya@example.com',
      mobileNumber: '9876543210',
    );

    await repo.save(
      const UserPreferences(
        isAuthenticated: true,
        rememberMe: true,
        authToken: 'secret-tok',
        activeUser: user,
        apiBaseUrl: 'http://10.241.87.110:3000',
      ),
    );
    final loaded = await repo.load();
    expect(loaded.isAuthenticated, isTrue);
    expect(loaded.authToken, 'secret-tok');
    expect(loaded.activeUser?.email, 'priya@example.com');

    await repo.save(
      const UserPreferences(
        isAuthenticated: true,
        rememberMe: false,
        authToken: 'session-tok',
        activeUser: user,
      ),
    );
    final reloaded = await repo.load();
    expect(reloaded.isAuthenticated, isFalse);
    expect(reloaded.authToken, isNull);
  });
}
