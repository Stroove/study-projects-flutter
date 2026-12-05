import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/common.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, required this.session});
  final Session session;
  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool busy = false;
  Future<void> run(Future<void> Function() action) async {
    setState(() => busy = true);
    await perform(context, action);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.session, widget.session.push]),
    builder: (context, _) {
      final session = widget.session;
      final serverReady = session.user?['pushConfigured'] == true;
      return Scaffold(
        appBar: AppBar(title: const Text('Настройки уведомлений')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: SwitchListTile(
                title: const Text('Уведомления о назначении задач'),
                subtitle: const Text('Получать push при назначении вам задачи'),
                value: session.user?['notifications'] ?? true,
                onChanged: busy
                    ? null
                    : (value) => run(() async {
                        await session.change('PATCH', '/settings', {
                          'notifications': value,
                        });
                        if (value) await session.push.connect(session.userId);
                      }),
              ),
            ),
            const SizedBox(height: 16),
            Text(session.push.status),
            if (!serverReady)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('На сервере ещё не настроен ключ Firebase.'),
              ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: busy || !session.push.configured
                  ? null
                  : () => run(() => session.push.connect(session.userId)),
              child: const Text('Проверить подключение'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: busy || !session.push.ready || !serverReady
                  ? null
                  : () => run(() async {
                      await session.change('POST', '/push/test');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Тестовый push поставлен в очередь отправки',
                            ),
                          ),
                        );
                      }
                    }),
              child: const Text('Отправить тестовый push'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Для проверки сверните приложение. При назначении задачи уведомление появится в шторке Android. Нажатие откроет задачу.',
            ),
          ],
        ),
      );
    },
  );
}
