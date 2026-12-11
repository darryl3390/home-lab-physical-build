# Homelab Phase 3: Physical Build

An enterprise-style home lab built on used business hardware: a dedicated firewall, a managed PoE switch, an enterprise access point and a Proxmox virtualization host. It is segmented from the household network with VLANs and will host an Active Directory lab and a SOC stack (Splunk, Wazuh, Security Onion).

It replaces an earlier VirtualBox lab that struggled under the load of its host. The goal is hands-on experience with real equipment: applying security principles to build, manage and monitor the environment, and to respond to incidents the way they are handled in production.

This repository documents how the lab is designed, built, hardened and verified, including the problems hit along the way and how they were solved.

> All IP addresses, serial numbers and credentials are omitted from this repository.

![Physical network architecture](docs/images/architecture/homelab-physical-architecture_v3.0.png)

Full design, zones, controls and design decisions: [docs/architecture.md](docs/architecture.md)

---

## Goals

- Replicate a small-business network: perimeter firewall, managed switching, enterprise Wi-Fi and a hypervisor.
- Run the detection stack on dedicated compute instead of a shared desktop.
- Carry the existing lab VMs (domain controller, Windows client, Kali) onto Proxmox behind the physical firewall. The old lab's virtual firewall is retired, since OPNsense on the XGS now does that job.
- Build and validate everything in an isolated lab first, then promote the firewall to protect the household network.
- Document each step the way a production change would be documented: plan, change, verification, baseline.

## Architecture

```
ROOM 1 (household)                        ROOM 2 (lab rack)

ISP gateway ── MoCA ═══════ in-wall coax ═══════ MoCA ── Firewall (OPNsense)
     │                                                     │ trunk: VLANs 10–50
unmanaged switch                                   Managed PoE switch
     │                                              │        │         │
game consoles                                Access point  Proxmox   Admin endpoint
                                             (PoE)         host      (LAB)
```

- The household keeps running on the ISP gateway during the lab phase.
- The lab reaches the internet over a single MoCA link on the existing coax, so no walls were drilled.

## Hardware

| Role | Device | Status |
|---|---|---|
| Firewall | Sophos XGS 136 running OPNsense 26.7.11 (community NPU driver) | In service; rules verified in every zone; two-factor admin login |
| Switch | Aruba 2530-24G-PoE+ (J9773A) | In service; time synced from the firewall; firmware update blocked (R-02) |
| Wireless | Aruba AP-505 (Instant 8.13) | In service: three networks on HOME, IOT and GUEST |
| Hypervisor | Dell Precision 3450 SFF, Proxmox VE | In service on LAB; RAM, storage and NIC upgrades ordered |
| Lab uplink | TRENDnet TMO-312C MoCA 2.5 adapters (pair) | In service with a modem-side MoCA filter; R-08 on a one-week watch |
| Rack | 9U four-post open frame, 1U PDU | Assembled |
| Admin endpoint | HP Pavilion 10, Debian 13 (Xfce) | In service on LAB as LAB-ADM01 |

## Network segmentation

| VLAN | Name | Purpose | Policy |
|---|---|---|---|
| 10 | MGMT | Switch, AP and firewall management | Reachable only from MGMT (admin workstation exception pending); internet HTTPS only, for updates; temporary exception E-02 for AP firmware |
| 20 | HOME | Household devices (after promotion) | Internet; may start sessions to IOT; no access to MGMT or LAB except the admin workstation (pending); DNS forced through the firewall |
| 30 | IOT | Smart devices | Internet only; DNS forced through the firewall |
| 40 | GUEST | Visitors | Internet only; guests isolated from each other by AP rules; DNS forced through the firewall |
| 50 | LAB | Proxmox host, admin endpoint and VMs | No access to any other zone; internet on a rule that can be switched off; DNS forced through the firewall |

The full access matrix is in [docs/network-security-policy.md](docs/network-security-policy.md). Each VLAN has its own /24 subnet, numbered to match the VLAN ID, with the gateway on the firewall. The switch is layer 2 only; all routing and filtering happens on the firewall.

## Documentation

| Document | Contents |
|---|---|
| [docs/architecture.md](docs/architecture.md) | How the lab fits together: topology, zones and trust, port map, controls by layer, design decisions, target state |
| [docs/firewall-setup.md](docs/firewall-setup.md) | Sophos XGS 136 to OPNsense: arrival checks, install decision, patching, VLAN trunk, lockout-safe cutover, rules |
| [docs/network-security-policy.md](docs/network-security-policy.md) | VLAN access matrix: zones, allowed flows, exceptions, rule pattern |
| [docs/admin-endpoint.md](docs/admin-endpoint.md) | HP laptop rebuilt as a dedicated admin endpoint on LAB, and the encryption decision |
| [docs/proxmox-setup.md](docs/proxmox-setup.md) | Dell Precision with Proxmox VE: arrival checks, install, two-factor, the VLAN parent finding, upgrades |
| [docs/access-point-setup.md](docs/access-point-setup.md) | Aruba AP-505: firmware from end-of-maintenance to current, wireless networks, guest isolation |
| [docs/verification.md](docs/verification.md) | Zone tests from client devices, with expected and actual results |
| [docs/triage-log.md](docs/triage-log.md) | Firewall events investigated by hand, with verdicts |
| [docs/switch-setup.md](docs/switch-setup.md) | Aruba 2530: recovery from a previous owner's password, hardening, VLANs, verification |
| [docs/moca-uplink.md](docs/moca-uplink.md) | Ethernet over coax between rooms: performance baseline and encryption |
| [docs/rack-layout.md](docs/rack-layout.md) | Rack elevation and cabling conventions |
| [docs/risk-register.md](docs/risk-register.md) | Known risks, decisions and compensating controls |
| [docs/incidents/](docs/incidents/) | Incident reports: IR-2026-002, MoCA adapters degrading the household connection |
| [docs/images/](docs/images/) | Screenshots and photos referenced by the docs (addresses cropped, metadata stripped) |
| [configs/](configs/) | Sanitized configuration baselines |
| [scripts/sanitize-config.sh](scripts/sanitize-config.sh) | Strips credentials and addresses from a config before it is committed |

## Progress

- [x] Rack and PDU assembled
- [x] MoCA uplink installed, speed-tested and encrypted; band interference incident (IR-2026-002). Recurred Dec 2; fixed Dec 5 with a modem-side MoCA filter
- [x] Switch reset, hardened, segmented and verified; baseline saved
- [x] Switch web management restricted to HTTPS (self-signed certificate); new baseline saved
- [x] Access point arrival test: PoE+ power and Instant firmware confirmed
- [x] Firewall: OPNsense installed and patched, all copper ports verified, VLAN trunk to the switch, management moved to VLAN 10
- [x] Network security policy written and implemented as default-deny rules for all five zones; DHCP for client zones
- [x] Switch uses the firewall as default gateway and time source; sync confirmed
- [x] Proxmox host: arrival checks, install, two-factor login, in service on LAB
- [x] VLAN parent misconfiguration found and fixed during the first client tests
- [x] Access point: firmware upgraded from end-of-maintenance, three networks mapped to VLANs, open setup network removed (R-09 closed)
- [x] Per-zone rule verification from client devices: eight tests passed; policy promoted to v1.0
- [x] Cold-start recovery test passed
- [x] GUEST DNS forced through the firewall; IPv6 checked
- [x] Firewall driver and OPNsense updated in one maintenance window, behind ZFS snapshots
- [x] Firewall management hardened: root disabled, two-factor login
- [x] DNS forced through the firewall on every client zone
- [x] Dedicated admin endpoint built on LAB
- [ ] Proxmox upgrades (RAM, storage, mirror NIC), backups, migrate the lab VMs
- [ ] Attack VLAN for Kali, separated from the lab targets
- [ ] SOC stack: Splunk, Wazuh, Security Onion (mirror port)
- [ ] Firewall monitoring: log noise tuning, remote logging, IDS
- [ ] Promotion: firewall becomes the household perimeter

## Skills demonstrated

Network design and VLAN segmentation · layer-2 troubleshooting · control verification and evidence · event triage · hypervisor deployment and MFA · patch management with rollback · endpoint build and hardening · switch hardening (ArubaOS-Switch CLI) · password recovery and factory reset procedures · serial console access · MoCA networking · configuration baselining and sanitization · risk acceptance with compensating controls · firewall policy design and rule implementation (OPNsense) · lockout-safe change planning · firmware supply-chain verification · structured troubleshooting and change documentation

---

Detection lab: [soc-homelab](https://github.com/Darryl3390/soc-homelab) · Profile: [Darryl3390](https://github.com/Darryl3390)
