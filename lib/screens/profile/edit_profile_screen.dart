import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/editor_page.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Редактирование профиля',
    fields: [EditorField('name', 'Имя', initial: session.user?['name'] ?? '')],
    submitLabel: 'Сохранить',
    onSubmit: (values) async {
      await session.change('PATCH', '/profile', values);
      if (context.mounted) Navigator.pop(context);
    },
  );
}
