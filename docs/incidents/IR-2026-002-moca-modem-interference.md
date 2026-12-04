# IR-2026-002: MoCA Adapters Degrading the Household Internet Connection

| | |
|---|---|
| **Status** | Resolved |
| **Severity** | Medium: household-wide service degradation; no security impact |
| **Detected** | November 29, 2026 (degraded speeds on all household devices, all day) |
| **Resolved** | November 30, 2026, 09:19 ET |
| **Affected** | Every household device on the ISP gateway; lab uplink |
| **Root cause** | MoCA adapters operating at 1150 MHz (D-Low band) after a factory reset, beside the cable modem's frequencies |

---

## Summary

After the MoCA adapters were factory-reset and reconfigured with encryption on November 28, household internet speeds collapsed for every device. Isolation testing traced the problem to the MoCA link. The adapters had come back operating in the D-Low band (1150 MHz), next to the frequencies the cable modem uses on the same coax. Restricting both adapters to the D-High band and setting their starting frequency to 1450 MHz restored full household speeds, and the lab uplink now runs with lower latency under load than its original baseline.

## Timeline (Eastern time)

| When | Event |
|---|---|
| Nov 24 | MoCA link installed; baseline 934.63 / 50.24 Mbps, normal household speeds |
| Nov 28, early morning | Both adapters factory-reset; Enhanced Privacy and new admin passwords configured |
| Nov 29 | Household speeds degraded on all devices throughout the day |
| Nov 30, 02:53–03:04 | Wi-Fi tests: 15.5–61.8 Mbps down, 3.68–15.4 Mbps up; latency under load up to 9,865 ms, jitter up to 3,307 ms |
| Nov 30, 03:15 | **Isolation test:** coax unplugged from the Room 1 adapter; speeds recovered to 343–360 / 51.6–51.9 Mbps |
| Nov 30, 03:35 | Adapter band settings found: D-Ext, D-Low and D-High all enabled; last operating frequency 1150 MHz |
| Nov 30, 03:45–03:53 | D-Ext and D-Low disabled on both adapters; coax reconnected; speeds still degraded (72.9 / 41.0 Mbps) because the adapters had not left 1150 MHz |
| Nov 30, 03:55 | Coax unplugged again overnight to protect household service |
| Nov 30, 09:07 | Baseline with MoCA unplugged: 779 / 51.7 Mbps |
| Nov 30, ~09:15 | Last operating frequency set to 1450 MHz on both adapters; coax reconnected |
| Nov 30, 09:17–09:19 | **Household verified:** 776 / 51.4 and 768 / 53.6 Mbps with MoCA connected |
| Nov 30, 09:29 | **Lab uplink verified** through the MoCA link: 932.92 / 50.92 Mbps |

## Detection

Users noticed slow internet on every device. Speed tests confirmed it and showed extreme latency under load, which pointed to a signal or congestion problem rather than ordinary Wi-Fi weakness.

## Investigation

1. **Hypothesis:** the most recent change to anything on the shared coax was the MoCA reconfiguration on November 28. The unmanaged switch had been in place during the good November 24 tests, so it was an unlikely cause.
2. **Isolation:** unplugging only the Room 1 adapter's coax restored normal speeds immediately. That single change was enough to confirm the MoCA link as the cause.
3. **Configuration review:** the adapters' scan list allowed three bands, including D-Low (about 1125–1225 MHz), and the last operating frequency was 1150 MHz. Cable internet signals on the same coax run up toward that range, so a strong MoCA signal there can disrupt the modem.

## Root cause

The factory reset returned the adapters to default band settings, which let them operate in D-Low at 1150 MHz. The original November 24 setup had not caused interference, so the reset's defaults were the trigger. Disabling D-Low alone was not enough at first: the adapters kept their last operating frequency until it was changed directly.

## Resolution

On both adapters, configured one at a time with the laptop cabled directly to each:

- Scan list: **D-High only** (about 1350–1675 MHz), the band farthest from the cable modem's frequencies
- Last operating frequency: **1450 MHz**
- Saved and rebooted; coax and Ethernet reconnected

## Verification

| Test | Download | Upload | Latency under load (down / up) |
|---|---|---|---|
| Household, MoCA unplugged (reference) | 779 Mbps | 51.7 Mbps | n/a |
| Household, MoCA connected after fix | 768–776 Mbps | 51.4–53.6 Mbps | 39 / 197 ms |
| Lab uplink through MoCA after fix | 932.92 Mbps | 50.92 Mbps | **44 / 96 ms** |
| Lab uplink, original Nov 24 baseline | 934.63 Mbps | 50.24 Mbps | 65 / 109 ms |

The lab uplink matched its original throughput, with lower latency under load than before.

## Lessons learned

- **A factory reset restores more than passwords.** It also restores defaults, such as frequency bands, that were never consciously chosen the first time. After any reset, review every settings page, not only the one being changed.
- **Shared media need frequency planning.** MoCA and cable internet share the coax; the MoCA band should be chosen deliberately, not left on default.
- **Isolate one variable at a time.** Unplugging a single cable confirmed the cause in minutes.
- **Protect production first.** The household connection was restored by disconnecting the lab link overnight, and the fix was finished at a better time.
- **A related setup mistake:** after the fix, the lab-side test briefly showed a self-assigned address because the Room 1 adapter's Ethernet cable had not been reconnected after configuration. The checklist now includes reconnecting all cables before testing.

## Follow-up actions

- [x] Restrict both adapters to D-High; set the starting frequency to 1450 MHz
- [x] Re-baseline household and lab-uplink speeds
- [x] Record the band settings in [moca-uplink.md](../moca-uplink.md) and the [risk register](../risk-register.md) (R-08)
- [ ] After any future MoCA reset, re-apply the band settings before reconnecting the coax

## Evidence

Speed tests from a phone on home Wi-Fi unless noted. Times are from the device status bar.

| Stage | Screenshots |
|---|---|
| Nov 24 baseline over MoCA (lab side, wired) | ![Baseline A](../images/moca/01-baseline-2026-11-24-a.png) ![Baseline B](../images/moca/01-baseline-2026-11-24-b.png) |
| Nov 30, ~2:53–3:04 AM: household degraded with MoCA connected | ![Degraded A](../images/moca/02-degraded-household-a.png) ![Degraded B](../images/moca/02-degraded-household-b.png) ![Degraded C](../images/moca/02-degraded-household-c.png) |
| ~3:15–3:27 AM: speeds recover with the MoCA coax disconnected | ![Coax off A](../images/moca/03-coax-disconnected-a.png) ![Coax off B](../images/moca/03-coax-disconnected-b.png) |
| Band scan list before the fix: D-Ext, D-Low and D-High all allowed | ![Scan list](../images/moca/04-band-scan-list-before-fix.jpg) |
| ~9:07–9:19 AM: household after the fix, MoCA connected | ![After A](../images/moca/06-household-after-fix-a.png) ![After B](../images/moca/06-household-after-fix-b.png) |
| Lab uplink after the fix (wired through MoCA) | ![Lab uplink](../images/moca/07-lab-uplink-after-fix.png) |
