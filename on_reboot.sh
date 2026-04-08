#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/config"

LAST_PING_FILE="$DIR/last_ping"
LOG="$DIR/ping.log"

TODAY=$(TZ=$TIMEZONE date +%Y-%m-%d)
CURRENT_HOUR=$(TZ=$TIMEZONE date +%-H)

# If we're before the first scheduled ping, normal cron will handle today — do nothing
if [ "$CURRENT_HOUR" -lt "$FIRST_HOUR" ]; then
  echo "[$(TZ=$TIMEZONE date -Iseconds)] Reboot before first scheduled hour ($FIRST_HOUR:00), normal cron will handle today" >> "$LOG"
  exit 0
fi

# If we already pinged today (e.g. second reboot), do nothing
if [ -f "$LAST_PING_FILE" ] && [ "$(cat "$LAST_PING_FILE")" = "$TODAY" ]; then
  echo "[$(TZ=$TIMEZONE date -Iseconds)] Already pinged today, skipping reboot handler" >> "$LOG"
  exit 0
fi

# Missed at least one scheduled ping — fire immediately
echo "[$(TZ=$TIMEZONE date -Iseconds)] Missed pings detected, firing catchup ping" >> "$LOG"
"$DIR/ping_claude.sh" >> "$LOG" 2>&1

# Schedule INTERVAL_HOURS-interval pings for the rest of today using 'at'
if ! command -v at &>/dev/null; then
  echo "[$(TZ=$TIMEZONE date -Iseconds)] WARNING: 'at' not found, cannot schedule intra-day pings (install with: sudo apt install at)" >> "$LOG"
  exit 0
fi

NOW_EPOCH=$(date +%s)
MIDNIGHT_EPOCH=$(TZ=$TIMEZONE date -d "tomorrow 00:00" +%s)

NEXT_EPOCH=$((NOW_EPOCH + INTERVAL_HOURS * 3600))
SCHEDULED=0

while [ "$NEXT_EPOCH" -lt "$MIDNIGHT_EPOCH" ]; do
  NEXT_TIME_UTC=$(date -u -d "@$NEXT_EPOCH" +%H:%M)
  NEXT_TIME_LOCAL=$(TZ=$TIMEZONE date -d "@$NEXT_EPOCH" +%H:%M)
  printf '%s\n' "$DIR/ping_claude.sh >> $LOG 2>&1" | at "${NEXT_TIME_UTC} UTC" 2>/dev/null
  echo "[$(TZ=$TIMEZONE date -Iseconds)] Intra-day ping scheduled at $NEXT_TIME_LOCAL (local)" >> "$LOG"
  NEXT_EPOCH=$((NEXT_EPOCH + INTERVAL_HOURS * 3600))
  SCHEDULED=$((SCHEDULED + 1))
done

if [ "$SCHEDULED" -eq 0 ]; then
  echo "[$(TZ=$TIMEZONE date -Iseconds)] No more slots fit before midnight, done for today" >> "$LOG"
fi
