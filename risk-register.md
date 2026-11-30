# Risk Register

Known risks in the lab, the decision taken on each, and the controls in place. Reviewed as the build progresses.

| ID | Risk | Likelihood | Impact | Decision | Controls | Status |
|---|---|---|---|---|---|---|
| R-01 | MoCA signal leaks onto the provider's coax (no point-of-entry filter) | Low | Low | Accept, with compensating control | MoCA 2.5 Enhanced Privacy with a custom password; adapter admin passwords changed; install filter if the entry point becomes accessible | Accepted Nov 28, 2026 |
| R-02 | Switch firmware is an early 16.11 release missing later bug and security fixes | Medium | Low while isolated; higher after promotion | Accept until a legitimate firmware source is available | Switch isolated from the household network; management only on VLAN 10 over SSH; Telnet, TFTP, TR-69 and SNMP off; HTTPS-only web access planned. Firmware only from the vendor (portal access not obtained; next options: HPE support under the lifetime warranty, or a download through a business account) | Accepted Nov 29, 2026; revisit before promotion |
| R-03 | Switch web interface uses plain HTTP | Low (isolated lab) | Medium | Remediate before promotion | Management restricted to VLAN 10 | Open |
| R-04 | Firewall depends on an alpha community driver for its ports | Medium | Medium | Accept for the lab phase | Firewall stays behind the ISP gateway until validated; fallback hardware identified | Open |
| R-05 | Used hardware may retain previous owners' data or settings | Medium | Medium | Mitigate | Factory reset and verification on arrival; previous login history observed to survive a switch reset | Mitigated for the switch |
| R-07 | Factory-default SNMP community "public" with read-write access left enabled | Medium | High | Remediate | Community removed and verified with `show snmp-server`; baselines reviewed line by line before commit | Mitigated Nov 29, 2026 |
| R-08 | MoCA adapters on a default band interfere with the cable modem on the shared coax | Medium | High (household-wide outage) | Remediate | Adapters restricted to D-High with a 1450 MHz starting frequency; band settings documented and re-applied after any reset; see IR-2026-002 | Mitigated Nov 30, 2026 |
| R-06 | Firmware from unofficial sources could be tampered with | Low | High | Avoid | Firmware only from the vendor portal; checksums verified before install | In place |

**Scale:** Likelihood and Impact are rated Low, Medium or High.
