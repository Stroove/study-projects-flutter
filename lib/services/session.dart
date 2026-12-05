import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'api.dart';
import 'push_service.dart';

class Session extends ChangeNotifier {
  final api = Api();
  late final push = PushService(api);
  bool starting = true;
  String? startupError;
  Json? user;
  List<Project> projects = [];
  List<ProjectMember> members = [];
  List<ProjectTask> tasks = [];
  List<AppNotification> notifications = [];
  String get userId => user?['id'] ?? '';
  bool get signedIn => user != null;

  Future<void> start() async {
    starting = true;
    startupError = null;
    notifyListeners();
    await push.initialize();
    api.token = (await SharedPreferences.getInstance()).getString('session');
    try {
      if (api.token != null) {
        await refresh();
        if (signedIn) await push.connect(userId);
      }
    } catch (error) {
      startupError = error.toString();
    }
    starting = false;
    notifyListeners();
  }

  Future<void> acceptToken(String token) async {
    api.token = token;
    await refresh();
    if (!signedIn) {
      throw ApiException('Не удалось открыть сессию. Войдите заново');
    }
    await (await SharedPreferences.getInstance()).setString('session', token);
    await push.connect(userId);
  }

  Future<void> refresh() async {
    final token = api.token;
    if (token == null) return;
    try {
      final data = await api.request('GET', '/state');
      if (token != api.token) return;
      user = data['user'];
      projects = (data['projects'] as List)
          .map((value) => Project.fromJson(value))
          .toList();
      members = (data['members'] as List)
          .map((value) => ProjectMember.fromJson(value))
          .toList();
      tasks = (data['tasks'] as List)
          .map((value) => ProjectTask.fromJson(value))
          .toList();
      notifications = (data['notifications'] as List)
          .map((value) => AppNotification.fromJson(value))
          .toList();
      notifyListeners();
    } on ApiException catch (error) {
      if (!error.unauthorized) rethrow;
      if (token == api.token) await clear();
    }
  }

  Future<Json> change(String method, String path, [Json? data]) async {
    final result = await api.request(method, path, data);
    await refresh();
    return result;
  }

  Future<void> logout() async {
    try {
      await api.request('POST', '/logout');
    } finally {
      await clear();
    }
  }

  @override
  void dispose() {
    push.dispose();
    super.dispose();
  }

  Future<void> clear() async {
    api.token = null;
    await push.disconnect();
    user = null;
    projects = [];
    members = [];
    tasks = [];
    notifications = [];
    await (await SharedPreferences.getInstance()).remove('session');
    notifyListeners();
  }
}
