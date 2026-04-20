#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/config"

CLAUDE="$HOME/.local/bin/claude"

if [ ! -x "$CLAUDE" ]; then
  echo "[$(TZ=$TIMEZONE date -Iseconds)] ERROR: claude CLI not found at $CLAUDE" >&2
  exit 1
fi

SUCCESS=0

for account in "${ACCOUNTS[@]}"; do
  CONFIG_DIR="$HOME/.claude-$account"
  if CLAUDE_CONFIG_DIR="$CONFIG_DIR" "$CLAUDE" -p \
      --model haiku \
      --system-prompt "Reply with only a period." \
      --tools "" \
      --no-session-persistence \
      "." > /dev/null 2>&1; then
    echo "[$(TZ=$TIMEZONE date -Iseconds)] ping ok ($account)"
    SUCCESS=$((SUCCESS + 1))
  else
    echo "[$(TZ=$TIMEZONE date -Iseconds)] ping FAIL ($account)" >&2
  fi
done

# Record last_ping only if at least one account succeeded,
# so on_reboot.sh retries on a day where all pings failed.
if [ "$SUCCESS" -gt 0 ]; then
  TZ=$TIMEZONE date +%Y-%m-%d > "$DIR/last_ping"
fi

[ "$SUCCESS" -gt 0 ] || exit 1
