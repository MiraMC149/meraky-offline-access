import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/tasks_screen.dart';

class OfflineTasksApp extends StatelessWidget {
  const OfflineTasksApp({super.key, required this.state});

  final AppState state;

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF00695C),
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: 'Offline Tasks',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: state.themeMode,
        // What we saved on the device decides the first screen.
        home: switch (state.stage) {
          AppStage.onboarding => OnboardingScreen(
            onDone: state.finishOnboarding,
          ),
          AppStage.loggedOut => LoginScreen(state: state),
          AppStage.loggedIn => TasksScreen(state: state),
        },
      ),
    );
  }
}
