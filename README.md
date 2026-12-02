# ALSOOR

ALSOOR is the classifieds marketplace in this repository: the Flutter app (version 1.0.7+12), the Next.js website, and the Supabase migrations and edge functions. The admin screens live in the Flutter app under `lib/features/admin/` and on the website under `website/src/app/account/`.

This repository does not contain signing keys, service-role keys, database dumps, or seller contact exports. Those confidential files are delivered separately in the AES-256 package `ALSOOR_DEVELOPER_CONFIG.zip`. Unzip it into the project root so each file keeps its original path. Do not commit the extracted files.

## Flutter app

Requirements: Flutter SDK compatible with Dart `^3.11.4`.

```sh
cp config/supabase.example.json config/supabase.json
```

Put the public Supabase anon or publishable key in `config/supabase.json`. Leave the service-role key out of the app. The app rejects a service-role key at startup.

```sh
flutter pub get
flutter run --dart-define-from-file=config/supabase.json
```

iOS device builds also need `ios/Runner/GoogleService-Info.plist`, which is intentionally not in Git. Android signing files and Apple `.p8` keys stay outside Git.

## Website

Requirements: Node.js 20 or newer.

```sh
cd website
cp .env.example .env.local
npm install
npm run dev
```

Set `NEXT_PUBLIC_SUPABASE_ANON_KEY` in `.env.local` to the same public client key used by the app. The dev server runs on port 3000.

## Supabase

SQL migrations are in `supabase/migrations/` (130 files). Edge functions are in `supabase/functions/`. Do not deploy migrations or functions unless the project owner asks.

These function settings are read from the Supabase function environment, not from the repository:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `PUSH_DISPATCH_BEARER`
- `FIREBASE_SERVICE_ACCOUNT`
- `APPLE_IAP_ISSUER_ID`
- `APPLE_IAP_KEY_ID`
- `APPLE_IAP_PRIVATE_KEY`
- `ALLOW_XCODE_PIN_IAP`

`supabase/config.toml` references local secrets with `env(...)` placeholders only.

## Local files that stay untracked

- `config/supabase.json`
- `website/.env.local`
- `ios/Runner/GoogleService-Info.plist` and `google-services.json`
- `*.p8`, `*.p12`, keystores, and `key.properties`
- `alsoor-db-backups/`, root `alsoor_*.sql` dumps, and `tmp/`
- `tools/car-import/owner-attestation.json`
- `ios/build/`, `build/`, `.dart_tool/`, and `website/node_modules/`
