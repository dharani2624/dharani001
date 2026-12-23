import 'package:material_ui/material_ui.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'Urbania';
  static const String appSubtitle = 'Municipality Guide';
  static const String appVersion = '1.0.0';
  static const String packageId = 'com.example.urbania';
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.241.87.110:3000',
  );

  static const String disclaimerText =
      'Sample civic guidance is bundled for offline reference. Fees, forms, and office hours may vary—confirm with your local municipality before submitting an application.';

  static const String privacyNote =
      'Offline-first by design. Your bookmarks, checklists, personal notes, and reminders stay exclusively on this device.';

  static const List<String> popularQueries = [
    'birth certificate',
    'property tax',
    'water connection',
    'trade license',
    'building permit',
    'garbage pickup',
    'death certificate',
    'emergency',
  ];

  static const Map<String, IconData> categoryIcons = {
    'certificates': Icons.badge_outlined,
    'property_tax': Icons.home_work_outlined,
    'water': Icons.water_drop_outlined,
    'business': Icons.storefront_outlined,
    'building': Icons.architecture_outlined,
    'waste': Icons.recycling_outlined,
    'welfare': Icons.volunteer_activism_outlined,
  };

  static IconData iconForCategory(String key) {
    return categoryIcons[key] ?? Icons.account_balance_outlined;
  }
}
