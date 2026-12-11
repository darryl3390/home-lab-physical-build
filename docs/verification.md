# Verification Results

Each cell of the [access matrix](network-security-policy.md) is tested from a real client in the relevant zone, and the result is read from the firewall's live log rather than assumed. Tests run December 6–10, 2026, after the firewall, switch, access point and Proxmox host were all in place.

**Method:** a phone switched between the three wireless networks, a workstation on the HOME wireless network, and the Proxmox host on LAB. For each test, the expected result was written first, then compared with what the client saw and what the firewall logged.

## Zone tests

| # | Test | Expected | Result |
|---|---|---|---|
| 1 | IOT to HOME: browser on an IOT client to a HOME host | Blocked, logged | **Pass:** blocked by the IOT zone rule |
| 2 | HOME to IOT: ping from a HOME host to an IOT client | Allowed (policy L3) | **Pass:** 3 of 3 replies; the log shows the traffic passing |
| 3 | HOME, IOT and GUEST to their own gateway's web interface | Blocked, logged | **Pass:** none loaded; each blocked by its zone's internal-networks rule |
| 4 | Guest to guest: ping between two guest clients, with a control on HOME first | Isolated | **Pass:** the control replied on HOME; no replies on GUEST. Nothing appears in the firewall log because the AP drops this traffic |
| 5 | LAB to MGMT (HTTPS) and LAB to HOME (ping), from the Proxmox host | Blocked, logged | **Pass:** both timed out, blocked by the LAB zone rule |
| 6 | HOME supports real-time online applications: an online game on a workstation over HOME wireless | Connects and plays, no blocks | **Pass:** lag matched the client's hardware limits, not the network. Double NAT and bufferbloat noted |
| 7 | Cold-start recovery: orderly shutdown, then power-on with no manual steps | WAN up, clocks synced, wireless networks back, temporary exceptions still disabled | **Pass** |
| 8 | GUEST DNS enforcement: query a public resolver directly, then the firewall's resolver | Outside DNS blocked and logged; firewall DNS answers | **Pass:** the direct query timed out and was logged by the new rule; the same lookup through the gateway resolved |
| 9 | DNS enforcement on HOME, IOT and LAB: the same test from a client in each zone (workstation on HOME and IOT wireless, the admin endpoint and the Proxmox host on LAB) | Outside DNS blocked and logged; firewall DNS answers | **Pass, Dec 10:** every direct query failed (the Mac reports a timeout, Linux reports "connection refused"), each logged by its zone's rule; lookups through each gateway resolved |
| 10 | Regression after the driver and OPNsense updates | Internet from every zone, wireless addresses, management reachable, exceptions still disabled | **Pass, Dec 10:** checked after each of the two updates |

Also confirmed: DHCP and internet on HOME, IOT and GUEST; IOT and GUEST blocked from the MGMT gateway.

## Observations

- **Rule order in practice.** Test 3's blocks came from each zone's "internal networks" rule, not the "this firewall" rule after it, because each gateway address sits inside the internal-networks alias. The result is the same. The "this firewall" rule stays as a backstop for firewall addresses outside the alias.
- **The household network is protected.** The log showed a HOME client's attempt to reach a device on the household network blocked, confirming the ISP router's network is covered by the internal-networks alias.
- **Noise to tune before the SIEM.** NetBIOS broadcasts, IGMP and multicast discovery (mDNS) appear in the logs constantly. They will get no-log rules so real events stand out.
- **Reject shows as block.** The firewall's live log labels Reject rules as "block"; the rule's action is still Reject.
- **Retries are visible.** One blocked lookup produces three log entries, because the client retries before giving up.

## Not yet tested

- Exception E-01 (admin workstation): not built
- Syslog from MGMT to the SIEM (policy L1): not built
