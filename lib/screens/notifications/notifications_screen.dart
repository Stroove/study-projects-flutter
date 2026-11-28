import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../services/session.dart';
import '../../widgets/common.dart';
import '../tasks/task_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => PageBody(
    session: session,
    children: [
      if (session.notifications.any((notice) => !notice.seen))
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => perform(context, () async {
              await session.change('PATCH', '/notifications/read');
            }),
            child: const Text('Прочитать все'),
          ),
        ),
      if (session.notifications.isEmpty)
        const EmptyState(
          'Уведомлений пока нет',
          'Здесь появятся назначения задач.',
          icon: Icons.notifications_none,
        ),
      for (final notice in session.notifications)
        Card(
          child: ListTile(
            leading: Icon(
              notice.seen
                  ? Icons.notifications_outlined
                  : Icons.notifications_active_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(notice.title),
            subtitle: Text(displayDate(notice.created.toIso8601String())),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openPage(
              context,
              TaskScreen(session: session, taskId: notice.taskId),
            ),
          ),
        ),
    ],
  );
}
