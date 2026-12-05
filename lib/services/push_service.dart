import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/models.dart';
import 'api.dart';

// The configuration contains public Android app identifiers. The server key is stored separately.
Future<bool> initializeFirebase() async {
  if (Firebase.apps.isNotEmpty) return true;
  final config = jsonDecode(
    await rootBundle.loadString('assets/firebase_config.json'),
  ) as Json;
  if (config['appId'] == null) return false;
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: config['apiKey'],
      appId: config['appId'],
      messagingSenderId: config['messagingSenderId'],
      projectId: config['projectId'],
    ),
  );
  return true;
}

@pragma('vm:entry-point')
Future<void> handleBackgroundMessage(RemoteMessage message) async {
  await initializeFirebase();
  // Android displays the notification payload itself while the app is in the background.
}

class PushService extends ChangeNotifier {
  PushService(this.api);
  final Api api;
  final local = FlutterLocalNotificationsPlugin();
  bool configured = false;
  bool ready = false;
  String status = 'Firebase ещё не настроен';
  String? userId;
  Json? pendingOpen;
  bool initialized = false;
  StreamSubscription<String>? registrationChanges;
  StreamSubscription<RemoteMessage>? foregroundMessages;
  StreamSubscription<RemoteMessage>? openedMessages;

  Future<void> initialize() async {
    if (initialized) return;
    initialized = true;
    try {
      configured = await initializeFirebase();
      if (!configured) return;
      FirebaseMessaging.onBackgroundMessage(handleBackgroundMessage);
      await local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
        onDidReceiveNotificationResponse: (response) {
          if (response.payload != null) {
            open(jsonDecode(response.payload!) as Json);
          }
        },
      );
      await local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              'task_assignments',
              'Назначения задач',
              description: 'Новые задачи в учебных проектах',
              importance: Importance.high,
            ),
          );
      foregroundMessages = FirebaseMessaging.onMessage.listen(showForeground);
      openedMessages = FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => open(message.data),
      );
      registrationChanges = FirebaseMessaging.instance.onTokenRefresh.listen((
        registrationId,
      ) async {
        if (api.token == null || userId == null) return;
        try {
          await api.request('POST', '/devices', {
            'registrationId': registrationId,
          });
        } catch (_) {
          status = 'Не удалось обновить регистрацию устройства';
          notifyListeners();
        }
      });
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) pendingOpen = initial.data;
      final launch = await local.getNotificationAppLaunchDetails();
      final payload = launch?.notificationResponse?.payload;
      if (launch?.didNotificationLaunchApp == true && payload != null) {
        pendingOpen = jsonDecode(payload) as Json;
      }
      status = 'Войдите в аккаунт для получения push';
    } catch (error) {
      status = 'Ошибка настройки Firebase. Проверьте конфигурацию';
      debugPrint('Push initialization: $error');
    } finally {
      notifyListeners();
    }
  }

  Future<void> connect(String currentUserId) async {
    userId = currentUserId;
    if (!configured) return;
    final sessionToken = api.token;
    try {
      final permission = await FirebaseMessaging.instance.requestPermission();
      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        ready = false;
        status = 'Показ уведомлений запрещён в настройках Android';
        return;
      }
      final registrationId = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 15));
      if (registrationId == null) {
        throw StateError('FCM registration token is missing');
      }
      if (api.token != sessionToken || userId != currentUserId) return;
      await api.request('POST', '/devices', {'registrationId': registrationId});
      ready = true;
      status = 'Устройство зарегистрировано для push';
    } catch (error) {
      ready = false;
      status = 'Не удалось зарегистрировать устройство. Проверьте интернет и повторите';
      debugPrint('Push registration: $error');
    } finally {
      notifyListeners();
    }
  }

  void open(Json data) {
    if (data['taskId'] is! String || data['userId'] is! String) return;
    pendingOpen = data;
    notifyListeners();
  }

  Future<void> showForeground(RemoteMessage message) async {
    if (message.data['userId'] != userId) return;
    final notice = message.notification;
    if (notice == null) return;
    await local.show(
      id:
          (message.data['notificationId'] ?? message.messageId ?? '').hashCode &
          0x7fffffff,
      title: notice.title,
      body: notice.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_assignments',
          'Назначения задач',
          icon: 'ic_notification',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  Future<void> disconnect() async {
    userId = null;
    ready = false;
    pendingOpen = null;
    if (!configured) return;
    try {
      await local.cancelAll();
      await FirebaseMessaging.instance.deleteToken().timeout(
        const Duration(seconds: 10),
      );
    } catch (_) {
      /* A later login registers a new token. */
    }
  }

  @override
  void dispose() {
    registrationChanges?.cancel();
    foregroundMessages?.cancel();
    openedMessages?.cancel();
    super.dispose();
  }
}
