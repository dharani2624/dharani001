class ProcedureStep {
  final String id;
  final int order;
  final String title;
  final String description;
  final String locationOrPortal;
  final String tip;

  const ProcedureStep({
    required this.id,
    required this.order,
    required this.title,
    required this.description,
    required this.locationOrPortal,
    this.tip = '',
  });

  factory ProcedureStep.fromJson(Map<String, dynamic> json) {
    return ProcedureStep(
      id: json['id'] as String? ?? '',
      order: json['order'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      locationOrPortal: json['locationOrPortal'] as String? ?? '',
      tip: json['tip'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order': order,
        'title': title,
        'description': description,
        'locationOrPortal': locationOrPortal,
        'tip': tip,
      };
}

class RequiredDocument {
  final String id;
  final String name;
  final String copyType; // Original, Photocopy, Self-attested, Digital PDF
  final bool isMandatory;
  final String notes;

  const RequiredDocument({
    required this.id,
    required this.name,
    required this.copyType,
    required this.isMandatory,
    this.notes = '',
  });

  factory RequiredDocument.fromJson(Map<String, dynamic> json) {
    return RequiredDocument(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      copyType: json['copyType'] as String? ?? 'Photocopy',
      isMandatory: json['isMandatory'] as bool? ?? true,
      notes: json['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'copyType': copyType,
        'isMandatory': isMandatory,
        'notes': notes,
      };
}

class FeeItem {
  final String label;
  final String amount;
  final String notes;

  const FeeItem({
    required this.label,
    required this.amount,
    this.notes = '',
  });

  factory FeeItem.fromJson(Map<String, dynamic> json) {
    return FeeItem(
      label: json['label'] as String? ?? '',
      amount: json['amount'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        'amount': amount,
        'notes': notes,
      };
}

class Procedure {
  final String id;
  final String categoryId;
  final String title;
  final String summary;
  final String department;
  final String mode; // Online, In-Person, Hybrid
  final int estimatedDays;
  final String timelineLabel;
  final String feeSummary;
  final bool isFree;
  final bool isPopular;
  final bool isUrgent;
  final String validity;
  final String lastVerified;
  final String eligibility;
  final List<ProcedureStep> steps;
  final List<RequiredDocument> documents;
  final List<FeeItem> feeBreakdown;
  final List<String> commonMistakes;
  final List<String> keywords;

  const Procedure({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.summary,
    required this.department,
    required this.mode,
    required this.estimatedDays,
    required this.timelineLabel,
    required this.feeSummary,
    required this.isFree,
    required this.isPopular,
    required this.isUrgent,
    required this.validity,
    required this.lastVerified,
    required this.eligibility,
    required this.steps,
    required this.documents,
    required this.feeBreakdown,
    required this.commonMistakes,
    required this.keywords,
  });

  bool get isOnlineAvailable => mode == 'Online' || mode == 'Hybrid';
  bool get isInPersonRequired => mode == 'In-Person' || mode == 'Hybrid';

  factory Procedure.fromJson(Map<String, dynamic> json) {
    return Procedure(
      id: json['id'] as String? ?? '',
      categoryId: json['categoryId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      department: json['department'] as String? ?? '',
      mode: json['mode'] as String? ?? 'Hybrid',
      estimatedDays: json['estimatedDays'] as int? ?? 7,
      timelineLabel: json['timelineLabel'] as String? ?? '',
      feeSummary: json['feeSummary'] as String? ?? '',
      isFree: json['isFree'] as bool? ?? false,
      isPopular: json['isPopular'] as bool? ?? false,
      isUrgent: json['isUrgent'] as bool? ?? false,
      validity: json['validity'] as String? ?? 'N/A',
      lastVerified: json['lastVerified'] as String? ?? 'Sample Guide',
      eligibility: json['eligibility'] as String? ?? '',
      steps: (json['steps'] as List<dynamic>? ?? [])
          .map((e) => ProcedureStep.fromJson(e as Map<String, dynamic>))
          .toList(),
      documents: (json['documents'] as List<dynamic>? ?? [])
          .map((e) => RequiredDocument.fromJson(e as Map<String, dynamic>))
          .toList(),
      feeBreakdown: (json['feeBreakdown'] as List<dynamic>? ?? [])
          .map((e) => FeeItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      commonMistakes: (json['commonMistakes'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      keywords: (json['keywords'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  String toPlainTextSummary() {
    final buffer = StringBuffer()
      ..writeln('$title — Urbania Municipality Guide')
      ..writeln('Department: $department')
      ..writeln('Mode: $mode | Estimated Time: $timelineLabel | Fee: $feeSummary')
      ..writeln('')
      ..writeln('STEPS:');
    for (final step in steps) {
      buffer.writeln('${step.order}. ${step.title} — ${step.locationOrPortal}');
    }
    buffer.writeln('');
    buffer.writeln('REQUIRED DOCUMENTS:');
    for (final doc in documents) {
      final tag = doc.isMandatory ? 'Mandatory' : 'Optional';
      buffer.writeln('- ${doc.name} (${doc.copyType}, $tag)');
    }
    return buffer.toString().trim();
  }

  String toDocumentChecklistText() {
    final buffer = StringBuffer()
      ..writeln('Document Checklist: $title')
      ..writeln('');
    for (final doc in documents) {
      final req = doc.isMandatory ? 'Required' : 'Optional';
      buffer.writeln('[ ] ${doc.name} — ${doc.copyType} ($req)');
      if (doc.notes.isNotEmpty) {
        buffer.writeln('    Note: ${doc.notes}');
      }
    }
    return buffer.toString().trim();
  }
}
