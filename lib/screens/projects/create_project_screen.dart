import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/editor_page.dart';
import 'project_screen.dart';

class CreateProjectScreen extends StatelessWidget {
  const CreateProjectScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Новый проект',
    fields: const [
      EditorField('title', 'Название'),
      EditorField('description', 'Описание', multiline: true),
    ],
    submitLabel: 'Создать проект',
    onSubmit: (values) async {
      final result = await session.change('POST', '/projects', values);
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                ProjectScreen(session: session, projectId: result['id']),
          ),
        );
      }
    },
  );
}
