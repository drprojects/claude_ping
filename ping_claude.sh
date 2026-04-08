#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/config"

CLAUDE="$HOME/.local/bin/claude"

if [ ! -x "$CLAUDE" ]; then
  echo "[$(TZ=$TIMEZONE date -Iseconds)] ERROR: claude CLI not found at $CLAUDE" >&2
  exit 1
fi

# Minimal ping: smallest model, no tools, tiny system prompt, no session saved
"$CLAUDE" -p \
  --model haiku \
  --system-prompt "Reply with only a period." \
  --tools "" \
  --no-session-persistence \
  "." > /dev/null

echo "[$(TZ=$TIMEZONE date -Iseconds)] ping ok"

# Record today's date so on_reboot.sh knows a ping happened
TZ=$TIMEZONE date +%Y-%m-%d > "$DIR/last_ping"
