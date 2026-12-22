import 'package:material_ui/material_ui.dart';

import '../features/projects/projects_screen.dart';
import '../features/tools/tools_screen.dart';
import '../features/yarn/yarn_screen.dart';

/// Kerangka utama dengan menu bawah tiga tab: Proyek, Alat, Benang.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _screens = [ProjectsScreen(), ToolsScreen(), YarnScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack menjaga status tiap tab saat berpindah.
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_on_outlined),
            selectedIcon: Icon(Icons.grid_on),
            label: 'Proyek',
          ),
          NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(Icons.handyman),
            label: 'Alat',
          ),
          NavigationDestination(
            icon: Icon(Icons.texture_outlined),
            selectedIcon: Icon(Icons.texture),
            label: 'Benang',
          ),
        ],
      ),
    );
  }
}
