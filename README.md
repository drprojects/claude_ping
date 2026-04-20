# claude-ping

Automatically pings one or more Claude Code accounts on a configurable schedule to anchor their 5-hour token-limit windows to your workday.

Each ping invokes the `claude` CLI with the smallest model (`haiku`), no tools, a minimal system prompt, and a single-character message — the lowest possible token footprint.

## Prerequisites

- Claude Code CLI installed (`claude --version`)
- Each account in `ACCOUNTS` must have an active login at `$HOME/.claude-<name>`. Log in once per account by running `CLAUDE_CONFIG_DIR=$HOME/.claude-<name> claude` and completing `/login`.
- `cron` (runs by default on most Linux systems)
- `at` (optional, for reboot recovery — `sudo apt install at`)

## Setup

**1. (Optional) Edit `config` to adjust the schedule.**

**2. Install the cron jobs:**

```bash
./install_cron.sh
```

That's it. The cron fires automatically from now on — persists across reboots, no manual trigger needed.

## How it works

A cron job fires `ping_claude.sh` at computed intervals throughout the day. On every reboot, `on_reboot.sh` checks whether today's first ping was missed and recovers automatically.

### Normal day (defaults: first ping at 07:00, every 5h)

```
07:00 → ping  (window: 07:00–12:00)
12:00 → ping  (window: 12:00–17:00)
17:00 → ping  (window: 17:00–22:00)
22:00 → ping  (window: 22:00–03:00)
```

### Reboot recovery

| Reboot time | Behaviour |
|---|---|
| Before `FIRST_HOUR` | Do nothing — normal cron handles the first ping |
| After `FIRST_HOUR`, no ping yet today | Ping immediately, then schedule `INTERVAL_HOURS`-spaced pings via `at` until midnight |
| After `FIRST_HOUR`, already pinged today | Do nothing |

Example — machine reboots at 14:30 (defaults):
```
14:30 → immediate catchup ping
19:30 → at job (+5h)
→ next day back to normal cron
```

## Configuration

All settings live in `config` (shell key=value format). Edit and re-run `./install_cron.sh` to apply.

| Variable | Default | Description |
|---|---|---|
| `FIRST_HOUR` | `7` | Hour of first daily ping (0–23, 24h) |
| `INTERVAL_HOURS` | `5` | Hours between consecutive pings |
| `TIMEZONE` | `Europe/Zurich` | Timezone for scheduling |
| `DAYS` | `1-5` | Cron day-of-week (see below) |
| `ACCOUNTS` | `(gmail uzh)` | Bash array of account names. Each maps to `CLAUDE_CONFIG_DIR=$HOME/.claude-<name>`. |

**`DAYS` examples:**

```bash
DAYS=1-5    # Mon–Fri (default)
DAYS=*      # every day
DAYS=0,6    # weekends only
DAYS=1,3,5  # Mon, Wed, Fri
```

Ping hours are computed as `FIRST_HOUR`, `FIRST_HOUR + INTERVAL_HOURS`, `FIRST_HOUR + 2*INTERVAL_HOURS`, ... up to 23:59.

## Files

```
claude_ping/
├── config           # all user-configurable settings
├── ping_claude.sh   # invokes claude CLI, records last_ping date
├── on_reboot.sh     # reboot recovery logic
├── install_cron.sh  # installs/updates the crontab block from config
├── last_ping        # date of last successful ping (auto-created)
└── ping.log         # one log line per ping (auto-created)
```

## Inspecting state

```bash
# Live crontab
crontab -l

# Recent pings
tail -20 ping.log

# Last ping date
cat last_ping

# Pending at jobs (reboot recovery)
atq
```

## Ping details

At each scheduled time, `ping_claude.sh` iterates over `ACCOUNTS` and invokes the CLI once per account:

```
CLAUDE_CONFIG_DIR=$HOME/.claude-<name> claude -p \
    --model haiku \
    --system-prompt "Reply with only a period." \
    --tools "" \
    --no-session-persistence \
    "."
```

- Uses each account's existing Claude Code login (OAuth) — no API key needed
- No tools loaded, no session saved, minimal system prompt
- Per-account isolation: one account failing (expired login, rate limit) does not block the others
- `ping.log` contains one line per account per cycle, tagged `(account-name)`
- `last_ping` is updated whenever at least one account succeeds
