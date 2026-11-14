import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../services/session.dart';
import '../../widgets/editor_page.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Регистрация',
    fields: const [
      EditorField('name', 'Имя'),
      EditorField('email', 'Почта', email: true),
      EditorField('password', 'Пароль', password: true),
      EditorField('confirmation', 'Повторите пароль', password: true),
    ],
    submitLabel: 'Создать аккаунт',
    onSubmit: (values) async {
      if (values['password'] != values['confirmation']) {
        throw Exception('Пароли не совпадают');
      }
      final result = await session.api.request('POST', '/register', values);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Сохраните код восстановления'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Этот код позволит задать новый пароль. Он показывается один раз.',
              ),
              const SizedBox(height: 16),
              SelectableText(result['recovery']),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: result['recovery'])),
              child: const Text('Скопировать'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Я сохранил код'),
            ),
          ],
        ),
      );
      await session.acceptToken(result['token']);
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    },
  );
}
