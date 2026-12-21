import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:offline_tasks/app_state.dart';
import 'package:offline_tasks/data/task_api.dart';
import 'package:offline_tasks/data/task_repository.dart';
import 'package:offline_tasks/storage/prefs_store.dart';
import 'package:offline_tasks/storage/secure_store.dart';
import 'package:offline_tasks/storage/task_db.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A pretend server we can switch off.
class FakeServer {
  bool online = true;
  final created = <String>[];

  /// When set, list downloads wait for this before they answer.
  Completer<void>? hold;

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw http.ClientException('No connection');
    if (request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      created.add(body['todo'] as String);
      return http.Response('{"id": 255}', 201);
    }
    await hold?.future;
    return http.Response(
      jsonEncode({
        'todos': [
          {'id': 1, 'todo': 'Buy milk', 'completed': false, 'userId': 1},
          {'id': 2, 'todo': 'Call home', 'completed': true, 'userId': 1},
        ],
      }),
      200,
    );
  }
}

void main() {
  late Directory folder;
  late FakeServer server;

  /// Building a new AppState on the same storage is like relaunching the app.
  Future<AppState> launch() async {
    final prefs = await PrefsStore.open();
    final state = AppState(
      prefs: prefs,
      secure: SecureStore(),
      tasks: TaskRepository(
        api: TaskApi(MockClient(server.handle)),
        db: await TaskDb.open(),
        prefs: prefs,
      ),
    );
    await state.load();
    return state;
  }

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('offline_tasks_test');
    Hive.init(folder.path);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    server = FakeServer();
  });

  tearDown(() async {
    await Hive.close();
    await folder.delete(recursive: true);
  });

  Future<AppState> launchLoggedIn() async {
    final state = await launch();
    await state.finishOnboarding();
    await state.login();
    return state;
  }

  test('onboarding flag and login survive a relaunch', () async {
    expect((await launch()).stage, AppStage.onboarding);
    await launchLoggedIn();
    expect((await launch()).stage, AppStage.loggedIn);
  });

  test('cached list is still there when offline', () async {
    await (await launchLoggedIn()).tasks.refresh();

    server.online = false;
    final tasks = (await launch()).tasks;
    await tasks.refresh();

    expect(tasks.status, SyncStatus.offline);
    expect(tasks.tasks.map((task) => task.title), ['Buy milk', 'Call home']);
  });

  test('a task added offline is sent once we are back online', () async {
    final tasks = (await launchLoggedIn()).tasks;

    server.online = false;
    await tasks.addTask('Written on a plane');
    expect(tasks.outbox.single.sent, isFalse);

    server.online = true;
    await tasks.refresh();
    await tasks.refresh(); // a second sync must not send it twice
    expect(tasks.outbox.single.sent, isTrue);
    expect(server.created, ['Written on a plane']);
  });

  test('logout wipes user data but keeps the onboarding flag', () async {
    final state = await launchLoggedIn();
    await state.tasks.addTask('Private');

    await state.logout();

    expect(await state.secure.readToken(), isNull);
    expect(state.tasks.tasks, isEmpty);
    expect(state.tasks.outbox, isEmpty);
    expect(state.tasks.lastSync, isNull);
    expect(state.stage, AppStage.loggedOut); // not back to onboarding
  });

  test('a download that ends after logout does not refill the cache', () async {
    final state = await launchLoggedIn();
    server.hold = Completer<void>();
    final slowRefresh = state.tasks.refresh();

    await state.logout();
    server.hold!.complete();
    await slowRefresh;

    expect(state.tasks.tasks, isEmpty);
  });

  test('a token left over from an old install is removed', () async {
    FlutterSecureStorage.setMockInitialValues({'token': 'old'});
    final state = await launch();
    expect(await state.secure.readToken(), isNull);
  });

  test('reset goes back to onboarding', () async {
    final state = await launchLoggedIn();
    await state.resetApp();
    expect(state.stage, AppStage.onboarding);
  });
}
