class MunicipalOffice {
  final String id;
  final String name;
  final String zone;
  final String type;
  final String address;
  final String landmark;
  final String phone;
  final String email;
  final int openHour;
  final int closeHour;
  final List<int> workingWeekdays; // DateTime.monday (1) .. DateTime.sunday (7)
  final String hoursLabel;
  final List<String> services;

  const MunicipalOffice({
    required this.id,
    required this.name,
    required this.zone,
    required this.type,
    required this.address,
    required this.landmark,
    required this.phone,
    required this.email,
    required this.openHour,
    required this.closeHour,
    required this.workingWeekdays,
    required this.hoursLabel,
    required this.services,
  });

  bool isOpenAt(DateTime now) {
    if (!workingWeekdays.contains(now.weekday)) return false;
    final currentMinutes = now.hour * 60 + now.minute;
    return currentMinutes >= openHour * 60 && currentMinutes < closeHour * 60;
  }

  factory MunicipalOffice.fromJson(Map<String, dynamic> json) {
    return MunicipalOffice(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      zone: json['zone'] as String? ?? '',
      type: json['type'] as String? ?? 'Ward Office',
      address: json['address'] as String? ?? '',
      landmark: json['landmark'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      openHour: json['openHour'] as int? ?? 9,
      closeHour: json['closeHour'] as int? ?? 17,
      workingWeekdays: (json['workingWeekdays'] as List<dynamic>? ?? [1, 2, 3, 4, 5])
          .map((e) => e as int)
          .toList(),
      hoursLabel: json['hoursLabel'] as String? ?? 'Mon–Fri, 9:00 AM – 5:00 PM',
      services: (json['services'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
