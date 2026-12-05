import 'package:material_ui/material_ui.dart';

import 'screens/auth/login_screen.dart';
import 'screens/app_shell.dart';
import 'screens/tasks/task_screen.dart';
import 'services/session.dart';
import 'theme/app_theme.dart';

class StudyProjectsApp extends StatefulWidget {
  const StudyProjectsApp({super.key});
  @override
  State<StudyProjectsApp> createState() => _StudyProjectsAppState();
}

class _StudyProjectsAppState extends State<StudyProjectsApp> {
  final session = Session();
  final navigatorKey = GlobalKey<NavigatorState>();
  bool wasSignedIn = false;
  bool openingPush = false;

  Future<void> openPushTask() async {
    final data = session.push.pendingOpen;
    if (!session.signedIn || data == null || openingPush) return;
    session.push.pendingOpen = null;
    if (data['userId'] != session.userId) return;
    openingPush = true;
    try {
      await session.refresh();
      if (!mounted || data['userId'] != session.userId) return;
      final taskId = data['taskId'] as String;
      if (session.tasks.any((task) => task.id == taskId)) {
        await navigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => TaskScreen(session: session, taskId: taskId),
          ),
        );
      }
    } catch (error) {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      openingPush = false;
    }
  }

  void onSessionChanged() {
    if (wasSignedIn && !session.signedIn) {
      navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    wasSignedIn = session.signedIn;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) openPushTask();
    });
  }

  @override
  void initState() {
    super.initState();
    session.addListener(onSessionChanged);
    session.push.addListener(onSessionChanged);
    session.start();
  }

  @override
  void dispose() {
    session.removeListener(onSessionChanged);
    session.push.removeListener(onSessionChanged);
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) => MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Учебные проекты',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: session.starting
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : session.startupError != null
          ? Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(session.startupError!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: session.start,
                        child: const Text('Повторить подключение'),
                      ),
                      TextButton(
                        onPressed: () async {
                          await session.clear();
                          await session.start();
                        },
                        child: const Text('Перейти ко входу'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : session.signedIn
          ? AppShell(session: session)
          : LoginScreen(session: session),
    ),
  );
}
