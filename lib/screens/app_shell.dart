import 'package:material_ui/material_ui.dart';
import '../services/session.dart';
import 'home/home_screen.dart';
import 'projects/projects_screen.dart';
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.session});
  final Session session;
  @override
  State<AppShell> createState() => _AppShellState();
}
class _AppShellState extends State<AppShell> {
  int selected = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(selected == 0 ? 'Главная' : 'Проекты')),
    body: IndexedStack(index: selected, children: [HomeScreen(session: widget.session), ProjectsScreen(session: widget.session)]),
    bottomNavigationBar: NavigationBar(selectedIndex: selected, onDestinationSelected: (index) => setState(() => selected = index), destinations: const [NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Главная'), NavigationDestination(icon: Icon(Icons.folder_outlined), label: 'Проекты')]),
  );
}
