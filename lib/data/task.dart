/// A task that came from the server.
class Task {
  const Task({required this.id, required this.title, required this.done});

  final int id;
  final String title;
  final bool done;

  /// Server JSON. DummyJSON calls the text field "todo".
  factory Task.fromJson(Map<String, dynamic> json) => Task(
    id: json['id'] as int,
    title: json['todo'] as String,
    done: json['completed'] as bool,
  );

  /// What we store in Hive.
  factory Task.fromMap(Map map) => Task(
    id: map['id'] as int,
    title: map['title'] as String,
    done: map['done'] as bool,
  );

  Map<String, Object> toMap() => {'id': id, 'title': title, 'done': done};
}

/// A task created on this device, waiting to be sent (or already sent).
class OutboxTask {
  const OutboxTask({
    required this.key,
    required this.title,
    required this.sent,
  });

  final int key;
  final String title;
  final bool sent;

  factory OutboxTask.fromMap(int key, Map map) => OutboxTask(
    key: key,
    title: map['title'] as String,
    sent: map['sent'] as bool,
  );
}
