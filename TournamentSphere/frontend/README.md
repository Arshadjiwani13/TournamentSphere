# TournamentSphere — Flutter app

Badminton tournament discovery, registration, UPI payments and live scores.
Backend: Supabase (see `../supabase/README.md`).

## Run locally

```bash
# 1. backend (from TournamentSphere/)
supabase start
# 2. app (from TournamentSphere/frontend/)
flutter pub get
flutter run -d chrome          # defaults to the local stack at 127.0.0.1:54321
```

Other environments:

```bash
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=<publishable-or-anon-key>
```

## Checks

```bash
flutter analyze
flutter test
flutter build web
```

Toolchain: Flutter 3.29.x / Dart 3.7 (see `pubspec.lock`).
