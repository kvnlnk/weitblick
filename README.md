# Weitblick

**20 Minuten Fokus. 20 Sekunden Horizont.**

Weitblick reminds you of the 20-20-20 rule: every 20 minutes of screen time, look at something
about 6 meters away for 20 seconds. Tray app for Linux and Windows, app for Android and iOS. Each
works on its own; pairing PC and phone is optional (later).

Work in progress. Development notes are in `CLAUDE.md`, the plan in `TASKS.md`.

## Development

Requirements: Flutter 3.50.1 (see `.fvmrc`), melos (`dart pub global activate melos`), and for
Linux builds `clang cmake ninja-build pkg-config libgtk-3-dev`.

```sh
melos bootstrap
melos run analyze
melos run test
cd apps/desktop && flutter run -d linux
```
