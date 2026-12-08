# Network Security Policy: VLAN Access Matrix

**Status:** v1.0, December 7, 2026. Implemented on the firewall December 3 and verified from a client in every zone December 6–7 ([verification.md](verification.md)). E-01 and the L1 syslog allow are verified when they are built.

Traffic between lab VLANs is denied unless this policy allows it. The policy governs every flow that crosses the firewall: between zones, to the firewall itself, and out to the internet. The switch separates traffic at layer 2; this policy decides what may cross at layer 3.

## Principles

- **Default deny.** Every allow is listed here with a reason.
- **Least privilege.** Each allow names the smallest source, destination and ports that work.
- **Lower trust never starts sessions into higher trust.** Replies to allowed sessions return automatically, because the firewall is stateful.
- **Management is reachable only from management**, plus one named exception (E-01).
- **Blocks are logged.** Denied traffic between zones is evidence for the SIEM, not noise.

## Zones

| VLAN | Zone | Trust | Contents |
|---|---|---|---|
| 10 | MGMT | Highest | Firewall, switch and access point management interfaces |
| 20 | HOME | Medium | Household laptops and phones; the admin workstation |
| 50 | LAB | Contained | Proxmox host, SIEM, practice and deliberately vulnerable VMs, physical test endpoint |
| 30 | IOT | Low | Smart TV, streaming devices, smart plugs |
| 40 | GUEST | Untrusted | Visitor devices |

LAB is rated "contained" rather than low. It holds valuable tools, such as the SIEM, but it also hosts malware practice, so nothing in it may reach the household.

## Access matrix

Read each row as "traffic starting in this zone may reach...".

| From \ To | MGMT | HOME | LAB | IOT | GUEST | Firewall services | Internet |
|---|---|---|---|---|---|---|---|
| **MGMT** | Allow | Deny | Limited (L1) | Deny | Deny | DNS, NTP, ping | HTTPS only (L2) |
| **HOME** | Admin workstation only (E-01) | Allow | Admin workstation only (E-01) | Limited (L3) | Deny | DNS, NTP, DHCP | Allow |
| **LAB** | Deny | Deny | Allow | Deny | Deny | DNS, NTP | Allow, can be cut (L4) |
| **IOT** | Deny | Deny | Deny | Allow | Deny | DNS, NTP, DHCP | Allow |
| **GUEST** | Deny | Deny | Deny | Deny | Deny (L5) | DNS, DHCP | Allow |

"Firewall services" means the zone's own gateway address only. The firewall's web interface counts as management, not as a service.

- **L1:** MGMT devices may send syslog to the SIEM in LAB. Nothing else. *(Added when the SIEM is built.)*
- **L2:** MGMT devices reach the internet only over HTTPS, for firmware and package updates.
- **L3:** HOME may start sessions to IOT for casting and device control. IOT can never start sessions to HOME.
- **L4:** LAB internet runs on its own rule, which is switched off during malware exercises.
- **L5:** guests cannot reach each other: access rules on the guest wireless network (verified).

## Rationale

- **MGMT:** whoever controls the firewall, switch or access point controls every zone. MGMT accepts no inbound sessions except E-01, and its own outbound reach is limited to logs and updates.
- **HOME:** trusted people, but phones and laptops browse the web and open email, the most common way malware arrives. HOME gets the internet and casting to IOT, nothing more.
- **LAB:** assumed hostile. Practice malware or a misconfigured VM must not touch the household.
- **IOT:** devices with weak, slow-to-patch firmware. They reach their cloud services and are otherwise fenced in.
- **GUEST:** unknown devices. Internet only, isolated from each other and from everything internal.

## Exception E-01: admin workstation

| Field | Value |
|---|---|
| Source | The admin workstation on HOME, by DHCP reservation |
| Destination and ports | MGMT: SSH and HTTPS management ports. LAB: Proxmox web interface, SSH, SIEM web interface |
| Reason | Managing the lab without moving the workstation to a management port each time |
| Controls | Logged allows; strong unique passwords; management interfaces listen only on these ports |
| Status | Reserved in the rule order; added once the workstation has a fixed HOME address |

## Exception E-02: access point firmware upgrades (temporary)

| Field | Value |
|---|---|
| Source | The access point's management address only |
| Destination and ports | Internet (not internal networks) on TCP/UDP 80 and 8200, through an alias |
| Reason | The access point's cloud firmware upgrade needs ports beyond the HTTPS-only MGMT internet allow (L2); found Dec 6 when an upgrade from end-of-maintenance firmware failed with these ports blocked |
| Controls | Logged; the rule stays disabled and is enabled only for the duration of an upgrade. The access point takes time from the firewall, so NTP to the internet stays blocked |
| Review | At each policy review; remove if firmware is loaded locally instead |

## Implementation

Every zone's rules follow the same ordered pattern on the firewall, so the rule base reads the same everywhere:

1. Allow DNS (and NTP where the matrix allows it) to the zone's own gateway.
2. The zone-specific allows listed above.
3. Block, and log, anything destined for internal networks (one alias covering all lab VLANs and the ISP router's network).
4. Block, and log, anything destined for the firewall itself.
5. Allow everything that is not internal: the internet.

The built-in anti-lockout rule keeps the web interface reachable from MGMT, and the default "allow everything" rules on MGMT are disabled. GUEST also rejects DNS and DNS over TLS to anything but the firewall (Dec 7), placed above its internet rule; the same rule is planned for HOME, IOT and LAB. See [firewall-setup.md](firewall-setup.md) for the build.

## Logging, review and exceptions

- **Logging:** every block in steps 3 and 4 is logged, as is every E-01 allow. Logs go to the SIEM once it exists.
- **Verification:** each matrix cell is tested from a device in each zone, and the results are recorded as a pass/fail table.
- **Review:** at every rule change and at least quarterly. Each change gets a configuration backup before and after.
- **Exceptions:** any allow not in the matrix gets an ID, a reason, controls and a review date in this document, plus a risk-register entry if it raises risk.

## Planned changes

- **Attack zone for Kali.** Kali moves out of LAB into its own VLAN, so attack traffic against the lab targets crosses the firewall, where it is logged and can be inspected. Proposed rules, to be finalized when the zone is built: the attack zone may reach only the lab targets in scope for an exercise; no zone may start sessions into it; internet off by default. Until then, the lab VMs share LAB.

## Open questions

- Casting relies on mDNS, which does not cross VLANs. Does the streaming box belong in HOME or IOT, and is an mDNS repeater needed? (Seen in practice Dec 7: see the [triage log](triage-log.md).)
- Should LAB internet default to off and be opened only for updates?
