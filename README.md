# Homelab Phase 3: Physical Build

An enterprise-style home lab built on used business hardware: a dedicated firewall, a managed PoE switch, an enterprise access point and a Proxmox virtualization host. It is segmented from the household network with VLANs and will host an Active Directory lab and a SOC stack (Splunk, Wazuh, Security Onion).

This repository documents how the lab is designed, built, hardened and verified, including the problems hit along the way and how they were solved.

> All IP addresses, serial numbers and credentials are omitted from this repository.

---

## Goals

- Replicate a small-business network: perimeter firewall, managed switching, enterprise Wi-Fi and a hypervisor.
- Run the detection stack on dedicated compute instead of a shared desktop.
- Build and validate everything in an isolated lab first, then promote the firewall to protect the household network.
- Document each step the way a production change would be documented: plan, change, verification, baseline.

## Architecture

```
ROOM 1 (household)                        ROOM 2 (lab rack)

ISP gateway ── unmanaged switch ── MoCA ═══ in-wall coax ═══ MoCA ── Firewall (OPNsense)
                    │                                                   │ trunk: VLANs 10–50
               game consoles                                    Managed PoE switch
                                                                 │        │         │
                                                          Access point  Proxmox   Test endpoint
                                                          (PoE)         host
```

- The household keeps running on the ISP gateway during the lab phase.
- The lab reaches the internet over a single MoCA link on the existing coax, so no walls were drilled.
- Inside Proxmox, a pfSense VM firewalls the internal lab segments (ATTACK, AD_LAB, DEFENDER), so lab attack traffic sits behind two firewalls.

## Hardware

| Role | Device | Status |
|---|---|---|
| Firewall | Sophos XGS 136 running OPNsense (community NPU driver) | Awaiting delivery |
| Switch | Aruba 2530-24G-PoE+ (J9773A) | Configured and verified |
| Wireless | Aruba AP-505 (Instant mode) | Awaiting setup |
| Hypervisor | Dell Precision 3450 SFF, Proxmox VE | Awaiting delivery |
| Lab uplink | TRENDnet TMO-312C MoCA 2.5 adapters (pair) | Installed, encrypted, tested |
| Rack | 9U four-post open frame, 1U PDU | Assembled |
| Test endpoint | HP Pavilion 10 (Linux) | Planned |

## Network segmentation

| VLAN | Name | Purpose | Policy |
|---|---|---|---|
| 10 | MGMT | Switch, AP and firewall management | Reachable only from the admin workstation |
| 20 | HOME | Household devices (after promotion) | Internet; no access to the lab |
| 30 | IOT | Smart devices | Internet only |
| 40 | GUEST | Visitors, captive portal | Internet only |
| 50 | LAB | Proxmox host and VMs | No access to HOME; log ports allowed to the SIEM |

Each VLAN has its own /24 subnet, numbered to match the VLAN ID, with the gateway on the firewall. The switch is layer 2 only; all routing and filtering happens on the firewall.

## Documentation

| Document | Contents |
|---|---|
| [docs/switch-setup.md](docs/switch-setup.md) | Aruba 2530: recovery from a previous owner's password, hardening, VLANs, verification |
| [docs/moca-uplink.md](docs/moca-uplink.md) | Ethernet over coax between rooms: performance baseline and encryption |
| [docs/rack-layout.md](docs/rack-layout.md) | Rack elevation and cabling conventions |
| [docs/risk-register.md](docs/risk-register.md) | Known risks, decisions and compensating controls |
| [docs/incidents/](docs/incidents/) | Incident reports: IR-2026-002, MoCA adapters degrading the household connection |
| [configs/](configs/) | Sanitized configuration baselines |
| [scripts/sanitize-config.sh](scripts/sanitize-config.sh) | Strips credentials and addresses from a config before it is committed |

## Progress

- [x] Rack and PDU assembled
- [x] MoCA uplink installed, speed-tested and encrypted; band interference incident resolved (IR-2026-002)
- [x] Switch reset, hardened, segmented and verified; baseline saved
- [ ] Access point: Instant setup and SSID-to-VLAN mapping
- [ ] Firewall: OPNsense install, VLAN gateways, firewall rules
- [ ] Proxmox host: install, VLAN-aware bridge, migrate the VirtualBox lab
- [ ] SOC stack: Splunk, Wazuh, Security Onion (mirror port)
- [ ] Promotion: firewall becomes the household perimeter

## Skills demonstrated

Network design and VLAN segmentation · switch hardening (ArubaOS-Switch CLI) · password recovery and factory reset procedures · serial console access · MoCA networking · configuration baselining and sanitization · risk acceptance with compensating controls · structured troubleshooting and change documentation
