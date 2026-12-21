import 'package:material_ui/material_ui.dart';

/// Shown until `onboarding_done` is saved in SharedPreferences.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Your tasks, even offline', style: text.headlineMedium),
                  const SizedBox(height: 24),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.airplanemode_active),
                    title: Text('Read without a connection'),
                    subtitle: Text('The last list you loaded stays on screen.'),
                  ),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.schedule_send),
                    title: Text('Add tasks any time'),
                    subtitle: Text('They send when you are back online.'),
                  ),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.lock_outline),
                    title: Text('Log out and it is gone'),
                    subtitle: Text('Your data is removed from this device.'),
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: onDone,
                    child: const Text('Get started'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
