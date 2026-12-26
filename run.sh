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
  # The newest iOS is listed last. Take its first iPhone.
  simulator=$(xcrun simctl list devices available | awk '
    /^-- / { found = 0 }
    /^ +iPhone / && !found && match($0, /[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+/) {
      id = substr($0, RSTART, RLENGTH); found = 1
    }
    END { print id }')
  if [ -z "$simulator" ]; then
    echo "No iPhone simulator found. Add one in Xcode, then run ./run.sh again." >&2
    exit 1
  fi
  echo "Starting an iPhone simulator."
  xcrun simctl bootstatus "$simulator" -b >/dev/null

  # Xcode 27 replaced Simulator with Device Hub.
  xcode=$(xcode-select -p)
  if [ -d "$xcode/../Applications/DeviceHub.app" ]; then
    open "$xcode/../Applications/DeviceHub.app"
  else
    open "$xcode/Applications/Simulator.app"
  fi
fi

cd apps/mobile
exec flutter run --dart-define-from-file=.env "$@"
