import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../data/task.dart';

/// LISTS AND CACHE -> Hive (the one structured store for this course).
///
/// A Hive "box" is like a small table of key -> value.
class TaskDb {
  TaskDb(this._cache, this._outbox);

  /// Copy of the server's list. Safe to lose: we can download it again.
  final Box<Map> _cache;

  /// Tasks created on this device. NOT safe to lose until they are sent.
  final Box<Map> _outbox;

  static Future<TaskDb> open() async => TaskDb(
    await Hive.openBox<Map>('tasks_cache'),
    await Hive.openBox<Map>('tasks_outbox'),
  );

  List<Task> get cachedTasks => _cache.values.map(Task.fromMap).toList();

  Future<void> replaceCache(List<Task> tasks) async {
    // Write the new list before removing old rows. If the app is killed halfway
    // through, the user still has something to read.
    final fresh = {for (final task in tasks) task.id: task.toMap()};
    await _cache.putAll(fresh);
    await _cache.deleteAll(
      _cache.keys.where((id) => !fresh.containsKey(id)).toList(),
    );
  }

  /// Newest first. The box key is the id.
  List<OutboxTask> get outbox => [
    for (final key in _outbox.keys)
      OutboxTask.fromMap(key as int, _outbox.get(key)!),
  ].reversed.toList();

  Future<void> addToOutbox(String title) =>
      _outbox.add({'title': title, 'sent': false});

  Future<void> markSent(OutboxTask task) =>
      _outbox.put(task.key, {'title': task.title, 'sent': true});

  Future<void> clear() async {
    await _cache.clear();
    await _outbox.clear();
  }
}
