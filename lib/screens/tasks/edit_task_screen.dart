import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../services/session.dart';
import '../../widgets/editor_page.dart';
import '../../widgets/task_fields.dart';

class EditTaskScreen extends StatelessWidget {
  const EditTaskScreen({super.key, required this.session, required this.task});
  final Session session;
  final ProjectTask task;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Редактирование задачи',
    fields: taskFields(session, task.projectId, task),
    submitLabel: 'Сохранить',
    onSubmit: (values) async {
      await session.change('PATCH', '/tasks/${task.id}', values);
      if (context.mounted) Navigator.pop(context);
    },
  );
}
