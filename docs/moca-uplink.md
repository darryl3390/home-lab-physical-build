# MoCA Uplink: Ethernet Over Existing Coax

**Result:** the lab rack in Room 2 reaches the internet over the house's in-wall coax at near-wired speed, with the link encrypted. Installed November 24, 2026; secured November 28, 2026.

## Why MoCA

The ISP gateway and the lab are in different rooms, and the walls could not be drilled. Both rooms already had coax, and the existing splitter is MoCA-rated (5–1675 MHz), so no new wiring was needed.

## Wiring

1. **Room 1:** ISP gateway LAN port → MoCA adapter 1; adapter 1's coax on the splitter's free output. The household's unmanaged switch is not in this path.
2. **Coax:** the signal crosses the existing house wiring.
3. **Room 2:** wall coax → MoCA adapter 2 → firewall WAN port.

Adapters: TRENDnet TMO-312C (MoCA 2.5, backward compatible with the splitter's MoCA 2.0 rating, NDAA/TAA compliant).

## Performance baseline

| Test (November 24, 2026) | Download | Upload | Idle latency | Latency under load (down / up) |
|---|---|---|---|---|
| Through MoCA | 934.63 Mbps | 50.24 Mbps | 12 ms | 65 / 109 ms |
| Wired directly at the gateway | 920.97 Mbps | 50.83 Mbps | 11 ms | 31 / 69 ms |

Throughput and idle latency match a direct connection. Latency under load ran higher in this single test; repeat tests and a firewall traffic shaper (FQ-CoDel) are planned.

## Security

**Risk:** without a point-of-entry filter where the coax enters the building, MoCA signal can leak onto the provider's line outside.

**Constraint:** the coax entry point is not accessible, so the filter cannot be installed now.

**Compensating controls:**

- **MoCA 2.5 Enhanced Privacy** enabled on both adapters with a custom password; the legacy per-band security options are left off.
- **Adapter admin passwords** changed from the published default.

**Lesson learned:** the first attempt broke the link. Both adapters share the same default management address, so with the coax connected, the browser could reach either one, and they ended up with mismatched settings. The fix was a factory reset of both, then configuring each with the laptop cabled directly to it and its coax unplugged.

## Frequency band configuration

| Setting | Value | Why |
|---|---|---|
| Scan list | D-High only (about 1350–1675 MHz) | Farthest band from the cable modem's frequencies on the shared coax |
| Last operating frequency | 1450 MHz | Starts the link inside D-High instead of a remembered default |

After the November 28 reset, the adapters defaulted to D-Ext, D-Low and D-High and settled at 1150 MHz, which degraded the household internet connection. See [IR-2026-002](incidents/IR-2026-002-moca-modem-interference.md). After restricting them to D-High:

| Test (November 30, 2026) | Download | Upload | Idle latency | Latency under load (down / up) |
|---|---|---|---|---|
| Through MoCA, D-High | 932.92 Mbps | 50.92 Mbps | 17 ms | 44 / 96 ms |

**After any adapter reset, re-apply the band settings before reconnecting the coax.**

**Update, Dec 2, 2026:** the household slowdown returned with the band settings confirmed unchanged on both adapters, so band selection reduced the interference without eliminating it. The likely cause is the MoCA signal reaching the cable modem's input at full strength and overloading its receiver. The uplink is disconnected until a MoCA filter (rated for MoCA 2.5, passing the cable band) is installed on the modem's coax input; see R-08 in the [risk register](risk-register.md).

**Update, Dec 5, 2026: fixed.** A MoCA filter was fitted on the modem's coax input and the uplink reconnected. Household Wi-Fi upload recovered from about 21 Mbps to 52 Mbps, the plan's ceiling, and held across five tests with MoCA connected:

| Test (household Wi-Fi) | Download | Upload | Jitter |
|---|---|---|---|
| Before the filter, MoCA connected | 446 Mbps | 20.8 Mbps | 5 ms |
| Filter on, MoCA disconnected | 512 Mbps | 51.5 Mbps | 2 ms |
| Filter on, MoCA connected (five tests) | 455–539 Mbps | 51.4–52.3 Mbps | 1–4 ms |

Clients on the lab's wireless networks measured 517–823 Mbps down and about 52 up on Dec 6. R-08 stays open for a one-week watch, since the Dec 2 recurrence appeared days after the first fix.

A point-of-entry filter at the house's coax entry remains an open item if that point becomes accessible; see R-01 in the [risk register](risk-register.md).

## Evidence

| | |
|---|---|
| Enhanced Privacy enabled (per-band legacy security off) | ![Enhanced Privacy](images/moca/05-enhanced-privacy-enabled.jpg) |
| Lab uplink after the band fix: 932.92 / 50.92 Mbps | ![Lab uplink](images/moca/07-lab-uplink-after-fix.png) |

The full before-and-after set is in [IR-2026-002](incidents/IR-2026-002-moca-modem-interference.md#evidence).
