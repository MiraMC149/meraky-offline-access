import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/task_repository.dart';
import 'storage_inspector_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.state});

  final AppState state;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final AppLifecycleListener _lifecycle;

  TaskRepository get _repo => widget.state.tasks;

  @override
  void initState() {
    super.initState();
    // Try again whenever the user returns to the app, for example after
    // switching airplane mode off.
    _lifecycle = AppLifecycleListener(onResume: _repo.refresh);
    // After the first frame, so the cached list is drawn before any network.
    WidgetsBinding.instance.addPostFrameCallback((_) => _repo.refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _addTask() async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _AddTaskDialog(),
    );
    if (title != null && title.isNotEmpty) await _repo.addTask(title);
  }

  Future<void> _logout() async {
    final unsent = _repo.outbox.where((task) => !task.sent).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: Text(
          unsent == 0
              ? 'Your token and saved tasks will be removed from this device.'
              : 'Tasks not sent yet: $unsent. Logging out deletes them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await widget.state.logout();
  }

  void _toggleOffline() {
    setState(() => _repo.api.simulateOffline = !_repo.api.simulateOffline);
    _repo.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final simulating = _repo.api.simulateOffline;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(
            tooltip: simulating ? 'Go back online' : 'Simulate offline',
            icon: Icon(simulating ? Icons.wifi_off : Icons.wifi),
            onPressed: _toggleOffline,
          ),
          IconButton(
            tooltip: 'Storage inspector',
            icon: const Icon(Icons.storage),
            onPressed: () => openStorageInspector(context, widget.state),
          ),
          PopupMenuButton<VoidCallback>(
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => widget.state.setThemeMode(
                  isDark ? ThemeMode.light : ThemeMode.dark,
                ),
                child: Text(isDark ? 'Use light theme' : 'Use dark theme'),
              ),
              PopupMenuItem(value: _logout, child: const Text('Log out')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
      body: ListenableBuilder(
        listenable: _repo,
        builder: (context, _) => RefreshIndicator(
          onRefresh: _repo.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _SyncChip(repo: _repo),
                ),
              ),
              ..._rows(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _rows() {
    final tasks = _repo.tasks;
    final outbox = _repo.outbox;

    if (tasks.isEmpty && outbox.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(48),
          child: Center(
            child: _repo.status == SyncStatus.syncing
                ? const CircularProgressIndicator()
                : const Text(
                    'Nothing saved yet. Connect once and pull down to load '
                    'your tasks.',
                    textAlign: TextAlign.center,
                  ),
          ),
        ),
      ];
    }

    return [
      for (final task in outbox)
        ListTile(
          leading: Icon(task.sent ? Icons.cloud_done : Icons.schedule_send),
          title: Text(task.title),
          subtitle: Text(task.sent ? 'Sent' : 'Waiting to send'),
        ),
      for (final task in tasks)
        ListTile(
          leading: Icon(
            task.done ? Icons.check_circle : Icons.radio_button_unchecked,
          ),
          title: Text(task.title),
        ),
    ];
  }
}

/// Tells the user whether they are looking at live or saved data.
class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.repo});

  final TaskRepository repo;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, label) = switch (repo.status) {
      SyncStatus.syncing => (Icons.sync, 'Updating'),
      SyncStatus.online => (Icons.cloud_done, 'Up to date'),
      SyncStatus.offline => (Icons.cloud_off, 'Offline · ${_age()}'),
      SyncStatus.serverError => (
        Icons.error_outline,
        'Server problem · ${_age()}',
      ),
    };
    final warn =
        repo.status == SyncStatus.offline ||
        repo.status == SyncStatus.serverError;

    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      backgroundColor: warn ? colors.tertiaryContainer : null,
    );
  }

  String _age() {
    final time = repo.lastSync;
    if (time == null) return 'nothing saved yet';
    final minutes = DateTime.now().difference(time).inMinutes;
    final age = switch (minutes) {
      < 1 => 'just now',
      < 60 => '$minutes min ago',
      _ => '${minutes ~/ 60} h ago',
    };
    return repo.isStale ? 'saved $age, out of date' : 'saved $age';
  }
}

class _AddTaskDialog extends StatefulWidget {
  const _AddTaskDialog();

  @override
  State<_AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<_AddTaskDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add task'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'What needs doing?'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
