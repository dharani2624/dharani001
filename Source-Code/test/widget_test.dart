import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbania/app.dart';
import 'package:urbania/models/procedure.dart';
import 'package:urbania/models/service_category.dart';
import 'package:urbania/providers/urbania_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders Home dashboard and opens procedure detail', (tester) async {
    final controller = UrbaniaController();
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
    );

    await tester.pumpWidget(UrbaniaApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Urbania'), findsOneWidget);
    expect(find.text('Popular Procedures'), findsOneWidget);

    await tester.tap(find.text('Birth Certificate Registration'));
    await tester.pumpAndSettle();

    expect(find.text('Step 1: Submit Form CR-01'), findsOneWidget);
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('Hospital discharge slip'), findsOneWidget);
  });
}
