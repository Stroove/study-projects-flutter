import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/editor_page.dart';

class RecoverScreen extends StatelessWidget {
  const RecoverScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Восстановление пароля',
    introduction: 'Введите код, который вы сохранили при регистрации.',
    fields: const [
      EditorField('email', 'Почта', email: true),
      EditorField('recovery', 'Код восстановления'),
      EditorField('password', 'Новый пароль', password: true),
    ],
    submitLabel: 'Изменить пароль',
    onSubmit: (values) async {
      await session.api.request('POST', '/recover', values);
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Пароль изменён. Войдите с новым паролем'),
          ),
        );
      }
    },
  );
}
