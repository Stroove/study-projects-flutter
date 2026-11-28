import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../widgets/common.dart';
import 'edit_profile_screen.dart';
import 'notification_settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.session});
  final Session session;
  @override
  Widget build(BuildContext context) => PageBody(
    session: session,
    children: [
      const SizedBox(height: 16),
      Center(
        child: CircleAvatar(
          radius: 40,
          child: Text(
            (session.user?['name'] as String? ?? ' ')
                .substring(0, 1)
                .toUpperCase(),
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        session.user?['name'] ?? '',
        style: Theme.of(context).textTheme.headlineSmall,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 6),
      Text(session.user?['email'] ?? '', textAlign: TextAlign.center),
      const SizedBox(height: 28),
      Card(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Редактировать профиль'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  openPage(context, EditProfileScreen(session: session)),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Настройки уведомлений'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openPage(
                context,
                NotificationSettingsScreen(session: session),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      OutlinedButton.icon(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Выйти из аккаунта?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Остаться'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Выйти'),
                ),
              ],
            ),
          );
          if (confirmed == true && context.mounted) {
            await perform(context, session.logout);
          }
        },
        icon: const Icon(Icons.logout),
        label: const Text('Выйти из аккаунта'),
      ),
    ],
  );
}
