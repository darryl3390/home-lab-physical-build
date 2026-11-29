# Configuration Baselines

Sanitized snapshots of each device's configuration. Every file is dated so changes can be compared over time.

| File | Device | Date |
|---|---|---|
| `switch/LAB-SW01-baseline-2026-11-29-before-snmp-fix.txt` | Aruba 2530, before removing the default SNMP community | Nov 29, 2026 |
| `switch/LAB-SW01-baseline-2026-11-29.txt` | Aruba 2530, current baseline | Nov 29, 2026 |

## Adding a baseline

1. Capture the running configuration (on the switch: `no page`, then `show running-config`) and save it as `<device>-baseline-<YYYY-MM-DD>.raw.txt`.
2. Sanitize it:
   ```
   ./scripts/sanitize-config.sh configs/switch/LAB-SW01-baseline-2026-11-29.raw.txt
   ```
   This writes `LAB-SW01-baseline-2026-11-29.txt` with credentials, keys and addresses masked.
3. Read the sanitized file before committing. The script is a safety net, not a substitute for checking.
4. Commit only the sanitized file. `.raw.txt` files are excluded by `.gitignore`.
