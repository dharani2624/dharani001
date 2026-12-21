import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbania/models/procedure.dart';
import 'package:urbania/models/service_category.dart';
import 'package:urbania/providers/urbania_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  UrbaniaController makeSeededController() {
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
}
