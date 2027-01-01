#!/usr/bin/env bash
# Starts the maintenance routine (ROUTINE.md) when T3 Code has a new version, instead of every day.
#   ./watch.sh on       reads the routine's webhook URL from standard input, then keeps watch in the background
#   ./watch.sh test     starts the routine once, whatever the version, to check that everything is connected
#   ./watch.sh link     reads the webhook URL of the second routine (ADAPT.md) from standard input
#   ./watch.sh adapt    hands over to that second routine, when Quiet needs changes for a new version
#   ./watch.sh off      stops watching and forgets both URLs
#   ./watch.sh          checks now; this is what runs in the background
# The check runs each time T3 Code starts, and once a day in case the last attempt failed.
# It never starts an agent when the interface already matches the app.
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
app="${T3_APP:-/Applications/T3 Code (Beta).app}"
runtime="${T3CODE_HOME:-$HOME/.t3}/userdata/server-runtime.json" # T3 Code rewrites it at every start
label=quiet-t3code.watch
agent="$HOME/Library/LaunchAgents/$label.plist"
# Anyone who has these can start the routines: never committed, readable by you only.
hook="$root/.webhook"
adapt="$root/.webhook-adapt"
stop() { echo "$*" >&2; exit 1; }

# Keeps a routine's id and token, read from its webhook URL: the signal goes straight to T3 Code on this Mac.
keep() { # file
  local url
  IFS= read -r url || [[ -n "$url" ]] || stop "Pass the webhook URL on standard input."
  [[ "$url" =~ /hooks/([^/?#[:space:]]+/)?([A-Za-z0-9%:._-]+/[A-Za-z0-9_-]+)[[:space:]]*$ ]] || stop "This is not a routine webhook URL."
  (umask 077; echo "${BASH_REMATCH[2]}" >"$1")
}

# T3 Code may still be starting: wait up to five minutes. The URL goes through stdin to stay out of `ps`.
signal() { # file, what is starting
  local i port status
  for ((i = 0; i < 60; i++)); do
    port="$(plutil -extract port raw -o - "$runtime" 2>/dev/null)" || port=3773
    status="$(printf 'url = "http://127.0.0.1:%s/api/hooks/%s"\n' "$port" "$(cat "$1")" |
      curl -s -o /dev/null -w '%{http_code}' --max-time 20 -X POST -K -)" || true
    case "$status" in
    202) echo "$(date '+%F %T') $2: routine started"; return ;;
    000 | 429 | 5??) sleep "${WATCH_WAIT:-5}" ;;
    *) stop "$(date '+%F %T') $2: T3 Code refused the signal (HTTP $status). Check the routine and its URL." ;;
    esac
  done
  stop "$(date '+%F %T') $2: T3 Code did not answer."
}

case "${1:-}" in
on)
  keep "$hook"
  mkdir -p "$(dirname "$agent")"
  plutil -create xml1 "$agent"
  plutil -insert Label -string "$label" "$agent"
  plutil -insert ProgramArguments -array "$agent"
  plutil -insert ProgramArguments -string "$root/watch.sh" -append "$agent"
  plutil -insert EnvironmentVariables -dictionary "$agent"
  plutil -insert EnvironmentVariables.T3_APP -string "$app" "$agent"
  plutil -insert EnvironmentVariables.T3CODE_HOME -string "${T3CODE_HOME:-$HOME/.t3}" "$agent"
  plutil -insert WatchPaths -array "$agent"
  plutil -insert WatchPaths -string "$runtime" -append "$agent"
  plutil -insert StartCalendarInterval -json '{"Hour": 12, "Minute": 30}' "$agent"
  plutil -insert StandardOutPath -string "$root/watch.log" "$agent"
  plutil -insert StandardErrorPath -string "$root/watch.log" "$agent"
  launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$agent"
  echo "Watching for new versions of T3 Code. To stop: ./watch.sh off"
  ;;
link)
  keep "$adapt"
  ! cmp -s "$adapt" "$hook" || { rm "$adapt"; stop "This is the first routine's URL. Copy the second one's."; }
  echo "Linked. Quiet will be adapted by that routine when a new version needs it."
  ;;
adapt)
  [[ -s "$adapt" ]] || stop "No second routine: run ./watch.sh link first."
  signal "$adapt" "Adapting Quiet"
  ;;
off)
  launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
  rm -f "$agent" "$hook" "$adapt" "$root/.signaled"
  echo "No longer watching."
  ;;
"" | test)
  [[ -s "$hook" ]] || stop "Run ./watch.sh on first."
  version="v$(defaults read "$app/Contents/Info" CFBundleShortVersionString)"
  today="$version $(date +%F)"
  if [[ "${1:-}" != test ]]; then
    [[ "$version" != "$(cat "$root/built" 2>/dev/null)" ]] || exit 0
    # One signal a day for a given version.
    [[ "$today" != "$(cat "$root/.signaled" 2>/dev/null)" ]] || exit 0
  fi
  signal "$hook" "$version"
  [[ "${1:-}" == test ]] || echo "$today" >"$root/.signaled"
  ;;
*) stop "Usage: ./watch.sh [on|test|link|adapt|off]" ;;
esac
