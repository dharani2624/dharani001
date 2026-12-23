
import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'providers/urbania_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = UrbaniaController();
  await controller.initialize();
  runApp(UrbaniaApp(controller: controller));
}
