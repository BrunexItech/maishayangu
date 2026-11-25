# Maisha Yangu — Flutter client

Built against `../Maisha_Yangu_Master_Build_Spec.md`. See `../README.md` and
`../docs/` for the product/architecture context — this file is just local
setup.

## Setup

```sh
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs   # generates lib/core/database/app_database.g.dart
flutter pub run build_runner build  # regenerates lib/app/localization/app_localizations*.dart too, via `generate: true`
```

Both generated families are gitignored (`**/*.g.dart`, `app_localizations*.dart`)
— rerun the command above after pulling changes that touch `lib/core/database/app_database.dart`
or the `lib/app/localization/app_*.arb` files.

## Running against the backend

The client expects the API at `http://10.0.2.2:8080` by default (reaches
`localhost` from inside the Android emulator, where `backend/` runs on the
host during development). Override with:

```sh
flutter run --dart-define=API_BASE_URL=http://<host>:8080
```

## Tests

```sh
flutter analyze
flutter test
```

No device or emulator is available in the environment this was built in —
verification so far is `flutter analyze` (clean except informational
`material_ui` package-split notices from Flutter 3.47+), `flutter test`
(unit + widget tests, including one that drives a real in-memory SQLite
database), and live smoke tests of the backend this client talks to. Running
the actual app on a device/emulator and giving it a visual QA pass has not
been done — see `../docs/architecture/roadmap.md` for what's confirmed vs.
not yet.
