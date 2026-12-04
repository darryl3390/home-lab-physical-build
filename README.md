# Homelab Phase 3: Physical Build

An enterprise-style home lab built on used business hardware: a dedicated firewall, a managed PoE switch, an enterprise access point and a Proxmox virtualization host. It is segmented from the household network with VLANs and will host an Active Directory lab and a SOC stack (Splunk, Wazuh, Security Onion).

It replaces an earlier VirtualBox lab that struggled under the load of its host. The goal is hands-on experience with real equipment: applying security principles to build, manage and monitor the environment, and to respond to incidents the way they are handled in production.

This repository documents how the lab is designed, built, hardened and verified, including the problems hit along the way and how they were solved.

> All IP addresses, serial numbers and credentials are omitted from this repository.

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
game consoles                                Access point  Proxmox   Test endpoint
                                             (PoE)         host
```

- The household keeps running on the ISP gateway during the lab phase.
- The lab reaches the internet over a single MoCA link on the existing coax, so no walls were drilled.

## Hardware

| Role | Device | Status |
|---|---|---|
| Firewall | Sophos XGS 136 running OPNsense (community NPU driver) | Installed, patched, VLANs and rules in place |
| Switch | Aruba 2530-24G-PoE+ (J9773A) | Configured and verified |
| Wireless | Aruba AP-505 (Instant mode) | Arrival-tested; setup pending |
| Hypervisor | Dell Precision 3450 SFF, Proxmox VE | Delivered; arrival checks pending |
| Lab uplink | TRENDnet TMO-312C MoCA 2.5 adapters (pair) | Disconnected pending a modem-side filter (R-08) |
| Rack | 9U four-post open frame, 1U PDU | Assembled |
| Test endpoint | HP Pavilion 10 (Linux) | Planned |

## Network segmentation

| VLAN | Name | Purpose | Policy |
|---|---|---|---|
| 10 | MGMT | Switch, AP and firewall management | Reachable only from MGMT (admin workstation exception pending); internet HTTPS only, for updates |
| 20 | HOME | Household devices (after promotion) | Internet; may start sessions to IOT; no access to MGMT or LAB except the admin workstation (pending) |
| 30 | IOT | Smart devices | Internet only |
| 40 | GUEST | Visitors | Internet only; client isolation on the AP (planned) |
| 50 | LAB | Proxmox host and VMs | No access to any other zone; internet on a rule that can be switched off |

The full access matrix is in [docs/network-security-policy.md](docs/network-security-policy.md). Each VLAN has its own /24 subnet, numbered to match the VLAN ID, with the gateway on the firewall. The switch is layer 2 only; all routing and filtering happens on the firewall.

## Documentation

| Document | Contents |
|---|---|
| [docs/firewall-setup.md](docs/firewall-setup.md) | Sophos XGS 136 to OPNsense: arrival checks, install decision, patching, VLAN trunk, lockout-safe cutover, rules |
| [docs/network-security-policy.md](docs/network-security-policy.md) | VLAN access matrix: zones, allowed flows, exceptions, rule pattern |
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
- [x] MoCA uplink installed, speed-tested and encrypted; band interference incident (IR-2026-002). Recurred Dec 2: uplink disconnected pending a modem-side filter
- [x] Switch reset, hardened, segmented and verified; baseline saved
- [x] Switch web management restricted to HTTPS (self-signed certificate); new baseline saved
- [x] Access point arrival test: PoE+ power and Instant firmware confirmed
- [ ] Access point: Instant setup and SSID-to-VLAN mapping
- [x] Firewall: OPNsense installed and patched, all copper ports verified, VLAN trunk to the switch, management moved to VLAN 10
- [x] Network security policy written and implemented as default-deny rules for all five zones; DHCP for client zones
- [x] Switch uses the firewall as default gateway and time source
- [ ] Per-zone rule verification from client devices
- [ ] Proxmox host: install, VLAN-aware bridge, migrate the VirtualBox lab
- [ ] SOC stack: Splunk, Wazuh, Security Onion (mirror port)
- [ ] Promotion: firewall becomes the household perimeter

## Skills demonstrated

Network design and VLAN segmentation · switch hardening (ArubaOS-Switch CLI) · password recovery and factory reset procedures · serial console access · MoCA networking · configuration baselining and sanitization · risk acceptance with compensating controls · firewall policy design and rule implementation (OPNsense) · lockout-safe change planning · firmware supply-chain verification · structured troubleshooting and change documentation
