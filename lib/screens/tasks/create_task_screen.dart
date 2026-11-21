import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/editor_page.dart';
import '../../widgets/task_fields.dart';
import 'task_screen.dart';

class CreateTaskScreen extends StatelessWidget {
  const CreateTaskScreen({
    super.key,
    required this.session,
    required this.projectId,
  });
  final Session session;
  final String projectId;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Новая задача',
    fields: taskFields(session, projectId),
    submitLabel: 'Создать задачу',
    onSubmit: (values) async {
      final result = await session.change('POST', '/tasks', {
        ...values,
        'project_id': projectId,
      });
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) => TaskScreen(session: session, taskId: result['id']),
          ),
        );
      }
    },
  );
}
