#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/config"

# Load API key from .env if not already in environment
if [ -z "${ANTHROPIC_API_KEY:-}" ] && [ -f "$DIR/.env" ]; then
  source "$DIR/.env"
fi

if [ -z "${ANTHROPIC_API_KEY:-}" ]; then
  echo "[$(TZ=$TIMEZONE date -Iseconds)] ERROR: ANTHROPIC_API_KEY not set" >&2
  exit 1
fi

curl -sf -X POST https://api.anthropic.com/v1/messages \
  -H "x-api-key: $ANTHROPIC_API_KEY" \
  -H "anthropic-version: 2023-06-01" \
  -H "content-type: application/json" \
  -d '{"model":"claude-haiku-4-5-20251001","max_tokens":1,"messages":[{"role":"user","content":"."}]}' \
  > /dev/null

echo "[$(TZ=$TIMEZONE date -Iseconds)] ping ok"

# Record today's date so on_reboot.sh knows a ping happened
TZ=$TIMEZONE date +%Y-%m-%d > "$DIR/last_ping"
