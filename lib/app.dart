import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'shared/home_shell.dart';

class RajutApp extends StatelessWidget {
  const RajutApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rajut',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeShell(),
    );
  }
}
