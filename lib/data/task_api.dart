import 'dart:convert';

import 'package:http/http.dart' as http;

import 'task.dart';

/// The server answered, but with an error.
class ServerException implements Exception {
  const ServerException(this.statusCode);
  final int statusCode;
}

/// Talks to https://dummyjson.com, a free practice API. No key needed.
class TaskApi {
  TaskApi(this._client);

  final http.Client _client;

  static const _base = 'https://dummyjson.com/todos';
  static const _timeout = Duration(seconds: 8);

  /// Classroom switch: acts like airplane mode without touching the device.
  bool simulateOffline = false;

  Future<List<Task>> fetchTasks() async {
    _checkSwitch();
    final response = await _client
        .get(Uri.parse('$_base?limit=20'))
        .timeout(_timeout);
    _checkStatus(response);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return [
      for (final item in body['todos'] as List)
        Task.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> createTask(String title) async {
    _checkSwitch();
    final response = await _client
        .post(
          Uri.parse('$_base/add'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'todo': title, 'completed': false, 'userId': 1}),
        )
        .timeout(_timeout);
    _checkStatus(response);
  }

  void _checkSwitch() {
    if (simulateOffline) throw http.ClientException('Simulated offline');
  }

  void _checkStatus(http.Response response) {
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw ServerException(response.statusCode);
    }
  }
}
