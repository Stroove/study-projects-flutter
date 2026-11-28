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
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Настройки уведомлений')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Card(
              child: SwitchListTile(
                title: const Text('Уведомления о назначении задач'),
                subtitle: const Text('Получать push при назначении вам задачи'),
                value: widget.session.user?['notifications'] ?? true,
                onChanged: busy
                    ? null
                    : (value) async {
                        setState(() => busy = true);
                        await perform(context, () async {
                          await widget.session.change('PATCH', '/settings', {
                            'notifications': value,
                          });
                        });
                        if (mounted) setState(() => busy = false);
                      },
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Push ещё не подключены. Настройка сохранена и будет использоваться после подключения Firebase. История назначений доступна во вкладке «Уведомления».',
            ),
          ],
        ),
      ),
    ),
  );
}
