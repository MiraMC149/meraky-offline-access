import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'storage_inspector_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Storage inspector',
            icon: const Icon(Icons.storage),
            onPressed: () => openStorageInspector(context, state),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Log in', style: text.headlineMedium),
                const SizedBox(height: 8),
                const Text(
                  'This is a demo login. It creates a fake token and saves it '
                  'in secure storage.',
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: state.login,
                  child: const Text('Log in as demo student'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
