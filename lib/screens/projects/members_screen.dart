import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../services/session.dart';
import '../../widgets/common.dart';

class MembersScreen extends StatelessWidget {
  const MembersScreen({
    super.key,
    required this.session,
    required this.projectId,
  });
  final Session session;
  final String projectId;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final project = session.projects
          .where((item) => item.id == projectId)
          .firstOrNull;
      return Scaffold(
        appBar: AppBar(title: const Text('Команда проекта')),
        body: PageBody(
          session: session,
          children: [
            if (project != null && project.ownerId == session.userId)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Код приглашения'),
                      const SizedBox(height: 8),
                      SelectableText(
                        project.code,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: project.code),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Код скопирован')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Скопировать код'),
                      ),
                    ],
                  ),
                ),
              ),
            const SectionTitle('Участники'),
            for (final member in session.members.where(
              (member) => member.projectId == projectId,
            ))
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(member.name.substring(0, 1).toUpperCase()),
                  ),
                  title: Text(member.name),
                  subtitle: Text(member.email),
                  trailing: Text(
                    project?.ownerId == member.id ? 'Владелец' : 'Участник',
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
