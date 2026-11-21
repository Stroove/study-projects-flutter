import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../services/session.dart';
import '../../widgets/common.dart';
import '../../widgets/task_card.dart';
import '../tasks/create_task_screen.dart';
import 'members_screen.dart';

class ProjectScreen extends StatefulWidget {
  const ProjectScreen({
    super.key,
    required this.session,
    required this.projectId,
  });
  final Session session;
  final String projectId;
  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  String filter = 'all';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final session = widget.session;
      final project = session.projects
          .where((item) => item.id == widget.projectId)
          .firstOrNull;
      if (project == null) {
        return const Scaffold(body: Center(child: Text('Проект недоступен')));
      }
      final tasks = session.tasks
          .where(
            (task) =>
                task.projectId == project.id &&
                (filter == 'all' || filter == task.status),
          )
          .toList();
      return Scaffold(
        appBar: AppBar(title: Text(project.title)),
        body: PageBody(
          session: session,
          children: [
            Text(
              project.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => openPage(
                context,
                MembersScreen(session: session, projectId: project.id),
              ),
              icon: const Icon(Icons.people_outline),
              label: const Text('Команда проекта'),
            ),
            if (project.ownerId == session.userId)
              FilledButton.icon(
                onPressed: () => openPage(
                  context,
                  CreateTaskScreen(session: session, projectId: project.id),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Добавить задачу'),
              ),
            const SectionTitle('Задачи'),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in {'all': 'Все', ...taskStatuses}.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: filter == entry.key,
                    onSelected: (_) => setState(() => filter = entry.key),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (tasks.isEmpty)
              const EmptyState(
                'Задач пока нет',
                'Здесь появятся задачи выбранного статуса.',
              ),
            for (final task in tasks) TaskCard(session: session, task: task),
          ],
        ),
      );
    },
  );
}
