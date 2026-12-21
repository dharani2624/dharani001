class FaqItem {
  final String id;
  final String topic;
  final String question;
  final String answer;

  const FaqItem({
    required this.id,
    required this.topic,
    required this.question,
    required this.answer,
  });

  factory FaqItem.fromJson(Map<String, dynamic> json) {
    return FaqItem(
      id: json['id'] as String? ?? '',
      topic: json['topic'] as String? ?? 'General',
      question: json['question'] as String? ?? '',
      answer: json['answer'] as String? ?? '',
    );
  }
}

class OfficialFormItem {
  final String code;
  final String title;
  final String department;
  final String purpose;
  final String whereToGet;

  const OfficialFormItem({
    required this.code,
    required this.title,
    required this.department,
    required this.purpose,
    required this.whereToGet,
  });

  factory OfficialFormItem.fromJson(Map<String, dynamic> json) {
    return OfficialFormItem(
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      department: json['department'] as String? ?? '',
      purpose: json['purpose'] as String? ?? '',
      whereToGet: json['whereToGet'] as String? ?? '',
    );
  }
}

class HolidayItem {
  final String dateLabel;
  final String name;
  final String officeStatus;

  const HolidayItem({
    required this.dateLabel,
    required this.name,
    required this.officeStatus,
  });

  factory HolidayItem.fromJson(Map<String, dynamic> json) {
    return HolidayItem(
      dateLabel: json['dateLabel'] as String? ?? '',
      name: json['name'] as String? ?? '',
      officeStatus: json['officeStatus'] as String? ?? 'Closed',
    );
  }
}

class EmergencyContact {
  final String id;
  final String title;
  final String number;
  final String category;
  final String availability;
  final String description;

  const EmergencyContact({
    required this.id,
    required this.title,
    required this.number,
    required this.category,
    required this.availability,
    required this.description,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      number: json['number'] as String? ?? '',
      category: json['category'] as String? ?? 'Civic',
      availability: json['availability'] as String? ?? '24/7',
      description: json['description'] as String? ?? '',
    );
  }
}

class ReferenceBundle {
  final List<FaqItem> faqs;
  final List<OfficialFormItem> forms;
  final List<HolidayItem> holidays;
  final List<EmergencyContact> emergencyContacts;

  const ReferenceBundle({
    required this.faqs,
    required this.forms,
    required this.holidays,
    required this.emergencyContacts,
  });

  factory ReferenceBundle.fromJson(Map<String, dynamic> json) {
    return ReferenceBundle(
      faqs: (json['faqs'] as List<dynamic>? ?? [])
          .map((e) => FaqItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      forms: (json['forms'] as List<dynamic>? ?? [])
          .map((e) => OfficialFormItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      holidays: (json['holidays'] as List<dynamic>? ?? [])
          .map((e) => HolidayItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      emergencyContacts: (json['emergencyContacts'] as List<dynamic>? ?? [])
          .map((e) => EmergencyContact.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
