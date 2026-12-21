import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'data/task_repository.dart';
import 'storage/prefs_store.dart';
import 'storage/secure_store.dart';

enum AppStage { onboarding, loggedOut, loggedIn }

/// Decides which screen to show, and owns login and logout.
class AppState extends ChangeNotifier {
  AppState({required this.prefs, required this.secure, required this.tasks});

  final PrefsStore prefs;
  final SecureStore secure;
  final TaskRepository tasks;

  AppStage stage = AppStage.onboarding;

  ThemeMode get themeMode => prefs.themeMode;

  /// Runs once at launch, before the first frame.
  Future<void> load() async {
    // The iOS Keychain can outlive an uninstall, so a reinstalled app may find
    // an old token. Prefs are gone by then, which tells us this is a first run.
    if (!prefs.hasRunBefore) {
      await secure.clear();
      await prefs.markHasRun();
    }
    await _updateStage();
  }

  Future<void> _updateStage() async {
    if (!prefs.onboardingDone) {
      stage = AppStage.onboarding;
    } else if (await secure.readToken() == null) {
      stage = AppStage.loggedOut;
    } else {
      stage = AppStage.loggedIn;
    }
    notifyListeners();
  }

  Future<void> finishOnboarding() async {
    await prefs.setOnboardingDone();
    await _updateStage();
  }

  /// Demo login. A real app sends credentials to a server and gets a JWT back.
  Future<void> login() async {
    final random = Random.secure();
    final fakeJwt = List.generate(
      24,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await secure.saveToken(fakeJwt);
    await _updateStage();
  }

  /// Removes everything that belongs to the user. Keeps device settings
  /// (theme, onboarding flag), because those are not the user's data.
  Future<void> logout() async {
    await secure.clear(); // 1. the secret goes first
    await tasks.clear(); // 2. then cached lists, queued writes, cache metadata
    await _updateStage();
  }

  /// Back to a fresh install. Handy between demos.
  Future<void> resetApp() async {
    await secure.clear();
    await tasks.clear();
    await prefs.clear();
    await prefs.markHasRun();
    await _updateStage();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await prefs.setThemeMode(mode);
    notifyListeners();
  }
}
