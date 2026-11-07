import 'package:material_ui/material_ui.dart';
import 'theme/app_theme.dart';
import 'screens/home/home_screen.dart';
class StudyProjectsApp extends StatelessWidget {
  const StudyProjectsApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Учебные проекты', theme: AppTheme.light,
    home: const HomeScreen(),
  );
}
