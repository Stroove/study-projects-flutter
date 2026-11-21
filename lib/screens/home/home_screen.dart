import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/common.dart';
import '../../widgets/task_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) {
    final mine = session.tasks
        .where((task) => task.assigneeId == session.userId)
        .toList();
    final active = mine.where((task) => task.status != 'done').toList();
    return PageBody(
      session: session,
      children: [
        const SizedBox(height: 8),
        Text(
          'Привет, ${session.user?['name'] ?? ''}!',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        const Text('Ваши задачи и ближайшие сроки'),
        const SizedBox(height: 24),
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Counter('${session.projects.length}', 'проектов'),
                _Counter('${active.length}', 'открыто'),
                _Counter('${mine.length - active.length}', 'готово'),
              ],
            ),
          ),
        ),
        const SectionTitle('Ближайшие задачи'),
        if (active.isEmpty)
          const EmptyState(
            'Всё под контролем',
            'Здесь появятся назначенные вам задачи с ближайшими сроками.',
            icon: Icons.task_alt,
          ),
        for (final task in active) TaskCard(session: session, task: task),
        if (mine.any((task) => task.status == 'done')) ...[
          const SectionTitle('Выполнено'),
          for (final task in mine.where((task) => task.status == 'done'))
            TaskCard(session: session, task: task),
        ],
      ],
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(value, style: Theme.of(context).textTheme.headlineMedium),
      Text(label),
    ],
  );
}
