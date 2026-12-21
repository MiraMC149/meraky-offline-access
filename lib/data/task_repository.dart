import 'package:flutter/foundation.dart';

import '../storage/prefs_store.dart';
import '../storage/task_db.dart';
import 'task.dart';
import 'task_api.dart';

enum SyncStatus { syncing, online, offline, serverError }

/// The only class that knows about both the network and the database.
///
/// CACHE STRATEGY
/// - Read:       show the cached list at once, then try the network.
/// - Success:    replace the cache and save the time.
/// - Failure:    keep the cache and say so on screen. Never a blank list.
/// - TTL:        after 10 minutes the list is still shown, marked "out of date".
/// - Invalidate: logout deletes it all.
class TaskRepository extends ChangeNotifier {
  TaskRepository({
    required this.api,
    required TaskDb db,
    required PrefsStore prefs,
  }) : _db = db,
       _prefs = prefs;

  static const cacheTtl = Duration(minutes: 10);

  final TaskApi api;
  final TaskDb _db;
  final PrefsStore _prefs;

  SyncStatus status = SyncStatus.syncing;

  /// Goes up on logout, so a slow download from before the logout can be
  /// recognised and thrown away instead of refilling the cache.
  int _session = 0;
  Future<void>? _running;

  List<Task> get tasks => _db.cachedTasks;
  List<OutboxTask> get outbox => _db.outbox;
  DateTime? get lastSync => _prefs.lastSync;

  bool get isStale {
    final time = lastSync;
    return time == null || DateTime.now().difference(time) > cacheTtl;
  }

  /// Sends queued writes, then downloads the list. Never throws when offline.
  Future<void> refresh() {
    final running = _running;
    if (running != null) return running; // one refresh at a time

    late final Future<void> current;
    current = _refresh().whenComplete(() {
      if (identical(_running, current)) _running = null;
    });
    return _running = current;
  }

  Future<void> _refresh() async {
    final session = _session;
    status = SyncStatus.syncing;
    notifyListeners();

    SyncStatus result;
    try {
      await _sendOutbox(session);
      if (session != _session) return;

      final fresh = await api.fetchTasks();
      if (session != _session) return; // logged out while we were waiting

      await _db.replaceCache(fresh);
      await _prefs.setLastSync(DateTime.now());
      result = SyncStatus.online;
    } on ServerException {
      result = SyncStatus.serverError;
    } on Exception {
      result = SyncStatus.offline; // no connection, or it timed out
    }

    if (session != _session) return;
    status = result;
    notifyListeners();
  }

  /// Saves on the device first, then tries to send. Works offline.
  Future<void> addTask(String title) async {
    await _db.addToOutbox(title);
    notifyListeners();
    await _running; // let a running refresh finish so ours includes this task
    await refresh();
  }

  Future<void> _sendOutbox(int session) async {
    // Oldest first, so the server sees them in the order they were made.
    final unsent = _db.outbox.reversed.where((task) => !task.sent).toList();
    for (final task in unsent) {
      await api.createTask(task.title);
      if (session != _session) return;
      // DummyJSON accepts new tasks but does not keep them, so we keep ours and
      // mark it sent. With a real server you would delete it from the outbox
      // here, because the next download would contain it.
      await _db.markSent(task);
      notifyListeners();
    }
  }

  Future<void> clear() async {
    _session++;
    _running = null;
    await _db.clear();
    await _prefs.clearCacheMeta();
    status = SyncStatus.syncing;
    notifyListeners();
  }
}
