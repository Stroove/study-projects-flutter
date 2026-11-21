import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/editor_page.dart';
import 'project_screen.dart';

class JoinProjectScreen extends StatelessWidget {
  const JoinProjectScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Вступить в проект',
    introduction: 'Попросите владельца проекта прислать код приглашения.',
    fields: const [EditorField('code', 'Код приглашения')],
    submitLabel: 'Присоединиться',
    onSubmit: (values) async {
      final result = await session.change('POST', '/join', values);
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
