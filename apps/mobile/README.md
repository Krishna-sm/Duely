# Duely

The Flutter app for iOS. It connects to Supabase running locally in Docker.

## Set up

You need Flutter 3.50.4 or newer, Xcode with an iOS simulator, Docker (running), and Node.js.

From the repo root, run:

```sh
./run.sh
```

It creates `apps/mobile/.env` with the local Supabase settings if you have none, starts Supabase if `.env` points to the local one, opens a simulator and runs the app. The first run downloads several images. An existing `.env` is never changed.

Anything you add is passed to `flutter run`, for example `./run.sh -d "iPhone 17"`.

### Without the script

1. From the repo root, run `npx supabase start`.
2. Run `cd apps/mobile`, then `cp .env.example .env`.
3. Fill in the two values in `.env`. `npx supabase status` prints them:

   | Name | Value |
   | --- | --- |
   | `SUPABASE_URL` | The project URL, `http://127.0.0.1:54321` |
   | `SUPABASE_PUBLISHABLE_KEY` | The publishable key, starting with `sb_publishable_` |

4. Open a simulator, then run the app from `apps/mobile`:

   ```sh
   flutter run --dart-define-from-file=.env
   ```

Plain `flutter run` does not read `.env`, so the app shows which values are missing.

After changing `.env`, stop the app and start it again. Hot reload does not pick up the new values.

To stop Supabase, run `npx supabase stop` from the repo root. Your local data is kept.

## What may go in `.env`

Git ignores `.env`, but its values are built into the app, so anyone with the app can read them.

- **Allowed:** the Supabase URL and the publishable key. Row-level security protects the data.
- **Never:** the secret or service role key, or the database password. The secret key bypasses row-level security.

## Check your changes

```sh
flutter analyze
flutter test
```
