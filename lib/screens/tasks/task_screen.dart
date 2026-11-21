import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../services/session.dart';
import '../../widgets/common.dart';
import 'edit_task_screen.dart';

class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key, required this.session, required this.taskId});
  final Session session;
  final String taskId;
  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  bool saving = false;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final session = widget.session;
      final task = session.tasks
          .where((task) => task.id == widget.taskId)
          .firstOrNull;
      if (task == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const EmptyState(
            'Задача недоступна',
            'Проверьте доступ к проекту.',
          ),
        );
      }
      final project = session.projects.firstWhere(
        (project) => project.id == task.projectId,
      );
      final isOwner = project.ownerId == session.userId;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Задача'),
          actions: [
            if (isOwner)
              IconButton(
                tooltip: 'Редактировать',
                onPressed: () => openPage(
                  context,
                  EditTaskScreen(session: session, task: task),
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
        body: PageBody(
          session: session,
          children: [
            Text(
              task.projectTitle,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(height: 12),
            Text(
              task.title,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 24),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('Исполнитель'),
                    subtitle: Text(task.assigneeName),
                  ),
                  ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Срок'),
                    subtitle: Text(displayDate(task.due)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.checklist),
                    title: const Text('Статус'),
                    subtitle: Text(taskStatuses[task.status]!),
                  ),
                ],
              ),
            ),
            const SectionTitle('Описание'),
            Text(
              task.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (isOwner || task.assigneeId == session.userId) ...[
              const SectionTitle('Изменить статус'),
              for (final entry in taskStatuses.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: saving || task.status == entry.key
                        ? null
                        : () async {
                            setState(() => saving = true);
                            await perform(context, () async {
                              await session.change(
                                'PATCH',
                                '/tasks/${task.id}/status',
                                {'status': entry.key},
                              );
                            });
                            if (mounted) setState(() => saving = false);
                          },
                    icon: Icon(
                      task.status == entry.key
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                    ),
                    label: Text(entry.value),
                  ),
                ),
            ],
          ],
        ),
      );
    },
  );
}
