#!/bin/sh
set -eu

cd "$(dirname "$0")"
env_file=apps/mobile/.env

start_supabase() {
  if ! docker info >/dev/null 2>&1; then
    echo "Docker is not running. Start Docker, then run ./run.sh again." >&2
    exit 1
  fi
  echo "Starting local Supabase. The first run downloads several images."
  npx --yes supabase start >/dev/null
}

if [ ! -f "$env_file" ]; then
  start_supabase
  settings=$(npx --yes supabase status -o env \
    --override-name api.url=SUPABASE_URL \
    --override-name auth.publishable_key=SUPABASE_PUBLISHABLE_KEY |
    grep -E '^(SUPABASE_URL|SUPABASE_PUBLISHABLE_KEY)=')
  printf '%s\n' "$settings" >"$env_file"
  echo "Created $env_file"
elif grep -Eq '^SUPABASE_URL="?http://(127\.0\.0\.1|localhost)[:/]' "$env_file"; then
  start_supabase
fi

if ! xcrun simctl list devices booted | grep -q Booted; then
  open -a Simulator
  tries=0
  until xcrun simctl list devices booted | grep -q Booted; do
    tries=$((tries + 1))
    if [ "$tries" -ge 60 ]; then
      echo "No simulator started. Open one in Simulator, then run ./run.sh again." >&2
      exit 1
    fi
    sleep 1
  done
fi

cd apps/mobile
exec flutter run --dart-define-from-file=.env "$@"
