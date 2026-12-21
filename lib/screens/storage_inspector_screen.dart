import 'package:material_ui/material_ui.dart';

import '../app_state.dart';

void openStorageInspector(BuildContext context, AppState state) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => StorageInspectorScreen(state: state),
    ),
  );
}

/// TEACHING AID: shows what each store holds right now.
/// Do not ship a screen like this in a real app.
class StorageInspectorScreen extends StatelessWidget {
  const StorageInspectorScreen({super.key, required this.state});

  final AppState state;

  Future<void> _reset(BuildContext context) async {
    Navigator.popUntil(context, (route) => route.isFirst);
    await state.resetApp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Storage inspector')),
      body: ListenableBuilder(
        listenable: Listenable.merge([state, state.tasks]),
        builder: (context, _) {
          final prefs = state.prefs.dump();
          final outbox = state.tasks.outbox;
          final unsent = outbox.where((task) => !task.sent).length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StoreCard(
                icon: Icons.tune,
                title: 'SharedPreferences',
                purpose: 'Settings and flags. Plain text.',
                rows: {
                  for (final entry in prefs.entries)
                    entry.key: '${entry.value}',
                },
              ),
              FutureBuilder<String?>(
                future: state.secure.readToken(),
                builder: (context, snapshot) {
                  final token = snapshot.data;
                  return _StoreCard(
                    icon: Icons.lock_outline,
                    title: 'Secure storage',
                    purpose: 'Secrets. Encrypted by the platform.',
                    rows: {
                      if (token != null) 'token': '${token.substring(0, 4)}…',
                    },
                  );
                },
              ),
              _StoreCard(
                icon: Icons.storage,
                title: 'Hive',
                purpose: 'Lists and cache.',
                rows: {
                  'tasks_cache': '${state.tasks.tasks.length} tasks',
                  'tasks_outbox': '${outbox.length} tasks, $unsent unsent',
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => _reset(context),
                child: const Text('Reset app to first launch'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({
    required this.icon,
    required this.title,
    required this.purpose,
    required this.rows,
  });

  final IconData icon;
  final String title;
  final String purpose;
  final Map<String, String> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(purpose),
            ),
            if (rows.isEmpty) const Text('Empty'),
            for (final row in rows.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(row.key)),
                    const SizedBox(width: 16),
                    Text(row.value),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
