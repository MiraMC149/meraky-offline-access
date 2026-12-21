# Offline Tasks (Session 4)

Settings go in SharedPreferences, secrets in flutter_secure_storage, lists in Hive.

## Setup

Needs Flutter 3.47 or newer (`flutter --version`, then `flutter upgrade` if older).

Run inside this folder. The first command adds the android, ios and web folders
and leaves the existing code alone:

```
flutter create --project-name offline_tasks --platforms=android,ios,web .
flutter pub get
flutter analyze
flutter test
flutter run
```

On Chrome, use a fixed port. Browser storage belongs to one address, so a new
port looks like a fresh install:

```
flutter run -d chrome --web-port 5000 --no-web-resources-cdn
```

The second flag serves Flutter's own files locally, so the page still opens when
the computer is offline.

For a release build on Android, add this line above `<application` in
`android/app/src/main/AndroidManifest.xml` (debug builds already have it):

```
<uses-permission android:name="android.permission.INTERNET"/>
```

## Where things are

| File | What it shows |
| --- | --- |
| `lib/storage/prefs_store.dart` | Flags and settings |
| `lib/storage/secure_store.dart` | Token |
| `lib/storage/task_db.dart` | Hive cache and outbox |
| `lib/data/task_repository.dart` | Cache strategy, offline queue |
| `lib/app_state.dart` | Startup decision, login, logout wipe |
| `lib/screens/storage_inspector_screen.dart` | Live view of all three stores |
| `test/storage_test.dart` | The success checks as tests |

Tasks come from https://dummyjson.com/todos, a free practice API. It accepts new
tasks but does not keep them, so the app keeps its own copy marked "Sent".
