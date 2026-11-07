import 'package:material_ui/material_ui.dart';
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Учебные проекты')),
    body: const Center(child: Icon(Icons.school_outlined, size: 80)),
  );
}
