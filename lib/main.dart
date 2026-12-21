import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'app_state.dart';
import 'data/task_api.dart';
import 'data/task_repository.dart';
import 'storage/prefs_store.dart';
import 'storage/secure_store.dart';
import 'storage/task_db.dart';

Future<void> main() async {
  // Plugins need this before they can be used ahead of runApp().
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  final prefs = await PrefsStore.open();
  final secure = SecureStore();
  final db = await TaskDb.open();

  final state = AppState(
    prefs: prefs,
    secure: secure,
    tasks: TaskRepository(
      api: TaskApi(http.Client()),
      db: db,
      prefs: prefs,
    ),
  );
  await state.load();

  runApp(OfflineTasksApp(state: state));
}
