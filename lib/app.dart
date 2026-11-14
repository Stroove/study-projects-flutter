import 'package:material_ui/material_ui.dart';
import 'screens/auth/login_screen.dart';
import 'services/session.dart';
import 'theme/app_theme.dart';
class StudyProjectsApp extends StatefulWidget {
  const StudyProjectsApp({super.key});
  @override
  State<StudyProjectsApp> createState() => _StudyProjectsAppState();
}
class _StudyProjectsAppState extends State<StudyProjectsApp> {
  final session = Session();
  @override
  void initState() { super.initState(); session.start(); }
  @override
  void dispose() { session.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) => MaterialApp(
      title: 'Учебные проекты', theme: AppTheme.light,
      home: session.starting
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : session.signedIn ? Scaffold(appBar: AppBar(title: const Text('Личный кабинет')), body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(session.user?['name'] ?? ''), TextButton(onPressed: session.logout, child: const Text('Выйти'))]))) : LoginScreen(session: session),
    ),
  );
}
