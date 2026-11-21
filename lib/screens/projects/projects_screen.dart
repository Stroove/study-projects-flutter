import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/common.dart';
import 'project_screen.dart';
import 'create_project_screen.dart';
import 'join_project_screen.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => PageBody(
    session: session,
    children: [
      FilledButton.icon(
        onPressed: () =>
            openPage(context, CreateProjectScreen(session: session)),
        icon: const Icon(Icons.add),
        label: const Text('Создать проект'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => openPage(context, JoinProjectScreen(session: session)),
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('Вступить по коду'),
      ),
      const SectionTitle('Мои проекты'),
      if (session.projects.isEmpty)
        const EmptyState(
          'Начните с проекта',
          'Создайте свой проект или присоединитесь к команде по коду.',
          icon: Icons.folder_open_outlined,
        ),
      for (final project in session.projects)
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => openPage(
              context,
              ProjectScreen(session: session, projectId: project.id),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.folder_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          project.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    project.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 18),
                  LinearProgressIndicator(
                    value: project.taskCount == 0
                        ? 0
                        : project.doneCount / project.taskCount,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${project.doneCount} из ${project.taskCount} задач выполнено',
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
