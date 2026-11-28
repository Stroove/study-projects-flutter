import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/session.dart';
import '../widgets/common.dart';
import 'home/home_screen.dart';
import 'projects/projects_screen.dart';
import 'notifications/notifications_screen.dart';
import 'profile/profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.session});
  final Session session;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int selected = 0;
  bool refreshing = false;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => refreshQuietly(),
    );
  }

  Future<void> refreshQuietly() async {
    if (refreshing || !widget.session.signedIn) return;
    refreshing = true;
    try {
      await widget.session.refresh();
    } catch (_) {
      /* Ручное обновление показывает ошибку пользователю. */
    }
    refreshing = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshQuietly();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final unread = session.notifications.where((notice) => !notice.seen).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          ['Главная', 'Проекты', 'Уведомления', 'Личный кабинет'][selected],
        ),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: () => perform(context, session.refresh),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: IndexedStack(
        index: selected,
        children: [
          HomeScreen(session: session),
          ProjectsScreen(session: session),
          NotificationsScreen(session: session),
          ProfileScreen(session: session),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (index) {
          setState(() => selected = index);
          refreshQuietly();
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Главная',
          ),
          const NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Проекты',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            label: 'События',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}
