import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.unauthorized = false});
  final String message;
  final bool unauthorized;
  @override
  String toString() => message;
}

class Api {
  String? token;
  static const baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
  Future<Json> request(String method, String path, [Json? body]) async {
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.headers['Content-Type'] = 'application/json';
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) request.body = jsonEncode(body);
      final response = await http.Response.fromStream(
        await request.send().timeout(const Duration(seconds: 10)),
      );
      final json = jsonDecode(response.body) as Json;
      if (response.statusCode != 200) {
        throw ApiException(
          json['error'] ?? 'Ошибка сервера',
          unauthorized: response.statusCode == 401,
        );
      }
      return json;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        'Не удалось подключиться к серверу. Проверьте, что он запущен на Mac, и повторите попытку.',
      );
    }
  }
}
