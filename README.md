# claude-ping

Automatically pings the Claude API on a configurable schedule to anchor your 5-hour token-limit windows to your workday.

Each ping uses the smallest possible model, a single-character message, and `max_tokens=1` — roughly 10–15 input tokens and 1 output token per call.

## How it works

A cron job fires `ping_claude.sh` at computed intervals throughout the day. On every reboot, `on_reboot.sh` checks whether today's first ping was missed and recovers automatically.

### Normal day (defaults: first ping at 07:00, every 5h, weekdays)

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

Example: machine reboots at 14:30 (defaults)
```
14:30 → immediate catchup ping
19:30 → at job (+5h)
→ next day back to normal cron
```

## Files

```
claude_ping/
├── config           # all user-configurable settings
├── ping_claude.sh   # fires the API call, records last_ping date
├── on_reboot.sh     # reboot recovery logic
├── install_cron.sh  # installs/updates the crontab block from config
├── .env             # ANTHROPIC_API_KEY (gitignored)
├── last_ping        # date of last ping (auto-created)
└── ping.log         # one log line per ping (auto-created)
```

## Setup

**1. Add your API key to `.env`:**

```
ANTHROPIC_API_KEY=sk-ant-...
```

**2. Install the cron jobs:**

```bash
./install_cron.sh
```

**3. (Optional) Verify `at` is available for reboot recovery:**

```bash
command -v at || sudo apt install at
```

## Configuration

All settings live in `config`. Edit and re-run `./install_cron.sh` to apply.

| Variable | Default | Description |
|---|---|---|
| `FIRST_HOUR` | `7` | Hour of first daily ping (0–23, 24h) |
| `INTERVAL_HOURS` | `5` | Hours between consecutive pings |
| `TIMEZONE` | `Europe/Zurich` | Timezone for scheduling |
| `DAYS` | `1-5` | Cron day-of-week (see below) |

**`DAYS` examples:**

```bash
DAYS=1-5    # Mon–Fri (default)
DAYS=*      # every day
DAYS=0,6    # weekends only
DAYS=1,3,5  # Mon, Wed, Fri
```

Ping hours are computed as `FIRST_HOUR`, `FIRST_HOUR + INTERVAL_HOURS`, `FIRST_HOUR + 2×INTERVAL_HOURS`, … up to 23:59.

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

## API call details

- Model: `claude-haiku-4-5-20251001` (smallest available)
- Message: `"."` (1 token)
- `max_tokens: 1`
- No system prompt
