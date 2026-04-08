#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/config"

PING="$DIR/ping_claude.sh"
MARKER_START="# claude-ping-start"
MARKER_END="# claude-ping-end"

# Compute ping hours from FIRST_HOUR + INTERVAL_HOURS steps, while < 24
HOURS=()
h=$FIRST_HOUR
while [ $h -lt 24 ]; do
  HOURS+=($h)
  h=$((h + INTERVAL_HOURS))
done

# Build cron block
NEW_BLOCK="$MARKER_START
TZ=$TIMEZONE
@reboot sleep 30 && $DIR/on_reboot.sh"
for hour in "${HOURS[@]}"; do
  NEW_BLOCK+="
0 $hour * * $DAYS $PING >> $DIR/ping.log 2>&1"
done
NEW_BLOCK+="
$MARKER_END"

# Strip old block, install new
EXISTING=$(crontab -l 2>/dev/null || true)
CLEANED=$(printf '%s\n' "$EXISTING" | awk "/$MARKER_START/{skip=1} skip && /$MARKER_END/{skip=0; next} !skip")
printf '%s\n%s\n' "$CLEANED" "$NEW_BLOCK" | crontab -

echo "Installed (TZ=$TIMEZONE, days=$DAYS):"
for hour in "${HOURS[@]}"; do
  printf "  %02d:00\n" "$hour"
done
