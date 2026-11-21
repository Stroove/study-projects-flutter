import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/session.dart';
import '../screens/tasks/task_screen.dart';
import 'common.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.session, required this.task});
  final Session session;
  final ProjectTask task;
  @override
  Widget build(BuildContext context) {
    final overdue =
        task.status != 'done' &&
        DateTime.parse(task.due).isBefore(DateUtils.dateOnly(DateTime.now()));
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        leading: Icon(
          task.status == 'done'
              ? Icons.check_circle_outline
              : Icons.radio_button_unchecked,
          color: task.status == 'done'
              ? Colors.green
              : Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          task.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(task.projectTitle),
              const SizedBox(height: 4),
              Text(
                '${taskStatuses[task.status]} · ${displayDate(task.due)}',
                style: TextStyle(
                  color: overdue ? Theme.of(context).colorScheme.error : null,
                ),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            openPage(context, TaskScreen(session: session, taskId: task.id)),
      ),
    );
  }
}
