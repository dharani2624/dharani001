import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbania/app.dart';
import 'package:urbania/data/services/auth_api_service.dart';
import 'package:urbania/models/procedure.dart';
import 'package:urbania/models/service_category.dart';
import 'package:urbania/models/user_data.dart';
import 'package:urbania/providers/urbania_controller.dart';

class _WidgetFakeAuthApi extends AuthApiService {
  @override
  Future<AuthSessionResponse> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    if (email.trim().toLowerCase() == 'demo@urbania.app' &&
        password == 'Urbania123') {
      return const AuthSessionResponse(
        token: 'fake-token',
        user: UserAccount(
          id: 'u-demo',
          fullName: 'Urbania Resident',
          email: 'demo@urbania.app',
          mobileNumber: '+15550101234',
        ),
      );
    }
    throw const ApiException(
      'Invalid email or password. Please check your credentials.',
      statusCode: 401,
    );
  }

  @override
  Future<ForgotPasswordResponse> requestPasswordReset({
    required String baseUrl,
    required String email,
  }) async {
    return const ForgotPasswordResponse(
      accountFound: true,
      message: 'Reset code generated.',
      devResetCode: '654321',
    );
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
  Future<void> logout({
    required String baseUrl,
    required String token,
  }) async {}
}

UrbaniaController _makeController({bool authenticated = true}) {
  final controller = UrbaniaController(authApi: _WidgetFakeAuthApi());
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
        title: 'Birth Certificate Registration',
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
            title: 'Submit Form CR-01',
            description: 'Upload documents.',
            locationOrPortal: 'Citizen Portal',
          ),
        ],
        documents: [
          RequiredDocument(
            id: 'd1',
            name: 'Hospital discharge slip',
            copyType: 'Original',
            isMandatory: true,
          ),
        ],
        feeBreakdown: [FeeItem(label: 'Registration', amount: 'Free')],
        commonMistakes: ['Name spelling mismatch'],
        keywords: ['birth'],
      ),
    ],
    prefs: UserPreferences(
      onboardingComplete: true,
      isAuthenticated: authenticated,
      authToken: authenticated ? 'fake-token' : null,
      activeUser: authenticated
          ? const UserAccount(
              id: 'u-demo',
              fullName: 'Urbania Resident',
              email: 'demo@urbania.app',
              mobileNumber: '+15550101234',
            )
          : null,
    ),
  );
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'gates unauthenticated users to Login page and navigates auth screens',
      (tester) async {
    final controller = _makeController(authenticated: false);
    await tester.pumpWidget(UrbaniaApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.textContaining('Invalid email or password'), findsNothing);

    await tester.enterText(find.byType(EditableText).at(0), 'demo@urbania.app');
    await tester.enterText(find.byType(EditableText).at(1), 'wrongpass');
    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid email or password'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).at(1), 'Urbania123');
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid email or password'), findsNothing);

    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.ensureVisible(find.text('Forgot Password?'));
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();
    expect(find.text('Recover Your Access'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'demo@urbania.app');
    await tester.ensureVisible(find.text('Reset Password'));
    await tester.tap(find.text('Reset Password'));
    await tester.pumpAndSettle();
    expect(find.text('Set New Password'), findsOneWidget);
    expect(find.text('6-Digit Reset Code'), findsOneWidget);
    await tester.tap(find.text('Back to Login'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create New Account'));
    await tester.tap(find.text('Create New Account'));
    await tester.pumpAndSettle();
    expect(find.text('Full Name'), findsOneWidget);
    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Auto-fill'));
    await tester.tap(find.text('Auto-fill'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsNothing);
    expect(find.text('Urbania'), findsOneWidget);
  });

  testWidgets('opens left sidebar from hamburger icon and switches sections',
      (tester) async {
    final controller = _makeController(authenticated: true);
    await tester.pumpWidget(UrbaniaApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Urbania'), findsOneWidget);

    await tester.tap(find.byTooltip('Open menu'));
    await tester.pumpAndSettle();

    for (final label in [
      'Home',
      'Guides',
      'Quiz',
      'Templates',
      'SLAs & Fees',
      'Reference',
      'Saved Items',
      'Settings',
      'Logout',
    ]) {
      expect(find.text(label), findsWidgets);
    }

    await tester.tap(find.text('Quiz'));
    await tester.pumpAndSettle();
    expect(find.text('Civic Knowledge Quiz'), findsOneWidget);

    await tester.tap(find.byTooltip('Open menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    expect(find.text('Templates & Forms'), findsOneWidget);

    await tester.tap(find.byTooltip('Open menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    final homeScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Birth Certificate Registration'),
      200,
      scrollable: homeScroll,
    );
    await tester.tap(find.text('Birth Certificate Registration'));
    await tester.pumpAndSettle();

    expect(find.text('Step 1: Submit Form CR-01'), findsOneWidget);
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('Hospital discharge slip'), findsOneWidget);
  });
}
