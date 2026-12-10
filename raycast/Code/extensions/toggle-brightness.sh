#!/usr/bin/env bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Toggle Brightness
# @raycast.mode silent

# Optional parameters:
# @raycast.icon ☀️

# Documentation:
# @raycast.author AceroM
# @raycast.authorURL https://raycast.com/AceroM

set -euo pipefail

PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

# Default to the laptop; Option-minus passes external.
display_filter="${1:-builtin}"

lunar_bin="$(command -v lunar || true)"

if [[ -n "$lunar_bin" ]]; then
  lunar_command=("$lunar_bin")
elif [[ -x "/Applications/Lunar.app/Contents/MacOS/Lunar" ]]; then
  lunar_command=("/Applications/Lunar.app/Contents/MacOS/Lunar" @)
else
  echo "Lunar not found. Install it with: brew install --cask lunar"
  exit 1
fi

# Lunar's CLI talks to the running app and now and then fails a read (busy
# applying adaptive brightness, display waking). Retry instead of exiting
# silently, and keep its error so the Hammerspoon alert can show it.
parse_brightness() {
  awk '
    $1 == "brightness:" && $2 ~ /^[0-9]+([.][0-9]+)?$/ {
      if (!found || $2 > brightest) brightest = $2
      found = 1
    }
    END {
      if (found) print brightest
    }
  '
}

current_brightness=""
last_error=""
for attempt in 1 2 3; do
  if output="$("${lunar_command[@]}" displays "$display_filter" brightness 2>&1)"; then
    current_brightness="$(parse_brightness <<<"$output")"
    [[ "$current_brightness" =~ ^[0-9]+([.][0-9]+)?$ ]] && break
  fi
  last_error="$output"
  sleep 0.3
done

if [[ ! "$current_brightness" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
  echo "Unable to read brightness from $display_filter displays: ${last_error:-no output}" >&2
  exit 1
fi

target_brightness="$(
  awk -v value="$current_brightness" \
    'BEGIN { print (value <= 0.5 ? "80" : "0") }'
)"

for attempt in 1 2 3; do
  if "${lunar_command[@]}" displays "$display_filter" brightness "$target_brightness" >/dev/null 2>&1; then
    exit 0
  fi
  sleep 0.3
done

echo "Lunar could not set $display_filter brightness to $target_brightness" >&2
exit 1
