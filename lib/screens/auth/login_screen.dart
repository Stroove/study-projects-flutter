import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/editor_page.dart';
import '../../widgets/common.dart';
import 'register_screen.dart';
import 'recover_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Учебные проекты',
    introduction: 'Соберите команду. Распределите задачи. Успейте к дедлайну.',
    fields: const [
      EditorField('email', 'Почта', email: true),
      EditorField('password', 'Пароль', password: true),
    ],
    submitLabel: 'Войти',
    onSubmit: (values) async {
      final result = await session.api.request('POST', '/login', values);
      await session.acceptToken(result['token']);
    },
    footer: Column(
      children: [
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => openPage(context, RegisterScreen(session: session)),
          child: const Text('Создать аккаунт'),
        ),
        TextButton(
          onPressed: () => openPage(context, RecoverScreen(session: session)),
          child: const Text('Восстановить пароль'),
        ),
      ],
    ),
  );
}
