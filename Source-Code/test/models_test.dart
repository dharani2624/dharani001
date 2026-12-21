import 'package:flutter_test/flutter_test.dart';
import 'package:urbania/models/office.dart';
import 'package:urbania/models/procedure.dart';
import 'package:urbania/models/user_data.dart';

void main() {
  group('Procedure model', () {
    test('parses JSON and generates plain text summary', () {
      final proc = Procedure.fromJson({
        'id': 'test_proc',
        'categoryId': 'certificates',
        'title': 'Test Birth Certificate',
        'summary': 'Register a birth.',
        'department': 'Vital Statistics',
        'mode': 'Hybrid',
        'estimatedDays': 5,
        'timelineLabel': '3–7 days',
        'feeSummary': 'Free',
        'isFree': true,
        'isPopular': true,
        'isUrgent': false,
        'validity': 'Lifetime',
        'lastVerified': 'v1.0',
        'eligibility': 'Parents',
        'steps': [
          {
            'id': 's1',
            'order': 1,
            'title': 'Collect slip',
            'description': 'From hospital.',
            'locationOrPortal': 'Records desk',
            'tip': 'Keep safe.',
          }
        ],
        'documents': [
          {
            'id': 'd1',
            'name': 'Parent ID',
            'copyType': 'Photocopy',
            'isMandatory': true,
            'notes': 'Self-attested',
          }
        ],
        'feeBreakdown': [
          {'label': 'Registration', 'amount': 'Free', 'notes': ''}
        ],
        'commonMistakes': ['Typo in name'],
        'keywords': ['birth'],
      });

      expect(proc.isOnlineAvailable, isTrue);
      expect(proc.isInPersonRequired, isTrue);
      expect(proc.toPlainTextSummary(), contains('Test Birth Certificate'));
      expect(proc.toDocumentChecklistText(), contains('Parent ID'));
    });
  });

  group('MunicipalOffice hours', () {
    final office = MunicipalOffice.fromJson({
      'id': 'hq',
      'name': 'City Hall',
      'zone': 'Central',
      'type': 'HQ',
      'address': '1 Plaza',
      'landmark': 'Library',
      'phone': '100',
      'email': 'a@b.gov',
      'openHour': 9,
      'closeHour': 17,
      'workingWeekdays': [1, 2, 3, 4, 5],
      'hoursLabel': 'Mon–Fri, 9–5',
      'services': ['Tax'],
    });

    test('reports open during weekday working hours and closed on Sunday', () {
      // Monday 10:30 AM
      expect(office.isOpenAt(DateTime(2026, 12, 21, 10, 30)), isTrue);
      // Monday 6:00 PM
      expect(office.isOpenAt(DateTime(2026, 12, 21, 18, 0)), isFalse);
      // Sunday 10:30 AM
      expect(office.isOpenAt(DateTime(2026, 12, 20, 10, 30)), isFalse);
    });
  });

  group('ProcedureProgress serialization', () {
    test('round-trips through JSON cleanly', () {
      final date = DateTime(2026, 12, 28);
      final original = ProcedureProgress(
        completedStepIds: const {'s1', 's2'},
        checkedDocumentIds: const {'d1'},
        isMarkedComplete: false,
        note: 'Ref #1234',
        reminderDate: date,
      );

      final decoded = ProcedureProgress.fromJson(original.toJson());
      expect(decoded.completedStepIds, {'s1', 's2'});
      expect(decoded.checkedDocumentIds, {'d1'});
      expect(decoded.note, 'Ref #1234');
      expect(decoded.reminderDate, date);
      expect(decoded.hasAnyActivity, isTrue);
    });
  });
}
