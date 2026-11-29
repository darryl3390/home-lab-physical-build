# MoCA Uplink: Ethernet Over Existing Coax

**Result:** the lab rack in Room 2 reaches the internet over the house's in-wall coax at near-wired speed, with the link encrypted. Installed November 24, 2026; secured November 28, 2026.

## Why MoCA

The ISP gateway and the lab are in different rooms, and the walls could not be drilled. Both rooms already had coax, and the existing splitter is MoCA-rated (5–1675 MHz), so no new wiring was needed.

## Wiring

1. **Room 1:** ISP gateway → unmanaged switch → MoCA adapter 1; adapter 1's coax on the splitter's free output.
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

The filter remains an open item if the entry point becomes accessible; see the [risk register](risk-register.md).
