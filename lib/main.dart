import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance(); // buat skema saat pertama kali dibuka
  runApp(const RajutApp());
}
