#!/usr/bin/env bash
# Serve the guides in docs/ on this computer and open them in a browser.
# Usage: ./open_guides.sh [port] [page]     e.g. ./open_guides.sh 8000 copter/flying.html
set -euo pipefail

PORT="${1:-8000}"
PAGE="${2:-index.html}"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../docs" && pwd)"
URL="http://localhost:${PORT}/${PAGE}"

cd "$DIR"
LOG="$(mktemp)"
python3 -u -m http.server "$PORT" --bind 127.0.0.1 >"$LOG" &
SERVER_PID=$!
trap 'kill "$SERVER_PID" 2>/dev/null || true; rm -f "$LOG"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Python prints "Serving HTTP" only once it has the port, so another program
# that already answers on it is never mistaken for this server.
until grep -q "Serving HTTP" "$LOG"; do
  if ! kill -0 "$SERVER_PID" 2>/dev/null; then
    echo "Server failed to start (is port $PORT already in use?)" >&2
    exit 1
  fi
  sleep 0.1
done

for b in google-chrome google-chrome-stable chromium chromium-browser xdg-open; do
  if command -v "$b" >/dev/null 2>&1; then
    "$b" "$URL" >/dev/null 2>&1 &
    break
  fi
done

echo "Serving $DIR at $URL  (Ctrl+C to stop)"
wait "$SERVER_PID"
