# Architecture

![Physical network architecture](images/architecture/homelab-physical-architecture_v3.0.png)

Interactive version, with clickable design decisions: download [the HTML file](images/architecture/homelab-physical-architecture_v3.0.html) and open it in a browser.

**Status:** current as of December 10, 2026. The design follows [network-security-policy.md](network-security-policy.md) v1.0. Where this document and a setup guide disagree, the setup guide records what was built and this document is out of date.

The lab is a small-business network built on used enterprise hardware. One firewall routes and filters every flow between five VLANs. A layer-2 switch carries those VLANs to the access point and the Proxmox host. The lab reaches the internet over a MoCA link through the house's coax, while the household stays on the ISP gateway until the firewall is promoted to protect it.

> No IP addresses, serial numbers or credentials appear in this repository. Each VLAN has its own /24 subnet, numbered to match the VLAN ID, with the gateway on the firewall.

---

## 1. Design principles

| Principle | How it shows up |
|---|---|
| Default deny | Every flow between zones is blocked unless the policy lists it with a reason |
| One enforcement point | The switch is layer 2 only. All routing, filtering and logging happens on the firewall |
| Least privilege | Each allow names the smallest source, destination and ports that work |
| Isolated management | Firewall, switch and AP management live on VLAN 10 and accept no sessions from other zones (one planned exception, E-01) |
| Contain the lab | LAB is treated as hostile. Nothing in it may reach the household, and its internet rule can be switched off |
| Verify, don't assume | Every control is tested from a client and recorded with expected and actual results ([verification.md](verification.md)) |
| Document like production | Each change gets a plan, a backup before and after, a verification step and a sanitized baseline |

## 2. Logical topology

```mermaid
flowchart TB
    ISP["ISP gateway<br/>(household router)"]
    MOCA["MoCA 2.5 link<br/>in-wall coax, encrypted"]
    FW["Firewall: OPNsense on Sophos XGS 136<br/>routing · filtering · DNS · DHCP · NTP"]
    SW["Switch: Aruba 2530-24G-PoE+<br/>layer 2 only"]
    AP["Access point: Aruba AP-505<br/>3 wireless networks"]
    PVE["Proxmox VE host<br/>Dell Precision 3450"]
    TEST["Admin endpoint LAB-ADM01<br/>(LAB access port)"]
    ADMIN["Admin laptop<br/>(MGMT access port)"]

    ISP --- MOCA --- FW
    FW ==>|"802.1Q trunk<br/>VLANs 10–50 tagged"| SW
    SW -->|"PoE+ · VLAN 10 untagged<br/>20, 30, 40 tagged"| AP
    SW -->|"VLAN 50 untagged"| PVE
    SW -->|"VLAN 50 untagged"| TEST
    SW -->|"VLAN 10 untagged"| ADMIN
```

The household network is unchanged during the lab phase: household devices still use the ISP gateway and its unmanaged switch. The firewall's WAN takes a DHCP address from the ISP gateway, so the lab sits behind two layers of NAT until promotion.

## 3. Zones and trust

| VLAN | Zone | Trust | Contents | Reaches |
|---|---|---|---|---|
| 10 | MGMT | Highest | Firewall, switch and AP management interfaces | Firewall services; internet over HTTPS only, for updates |
| 20 | HOME | Medium | Household laptops and phones (after promotion); admin workstation | Internet; may start sessions to IOT for casting; DNS forced through the firewall |
| 50 | LAB | Contained | Proxmox host, SIEM, practice and deliberately vulnerable VMs, admin endpoint | Internet on a rule that can be cut; nothing internal; DNS forced through the firewall |
| 30 | IOT | Low | Smart TV, streaming devices, smart plugs | Internet only; DNS forced through the firewall |
| 40 | GUEST | Untrusted | Visitor devices | Internet only; isolated from each other; DNS forced through the firewall |

```mermaid
flowchart LR
    MGMT["MGMT · VLAN 10"]
    HOME["HOME · VLAN 20"]
    IOT["IOT · VLAN 30"]
    GUEST["GUEST · VLAN 40"]
    LAB["LAB · VLAN 50"]
    NET(("Internet"))

    HOME -->|"casting only (L3)"| IOT
    HOME -.->|"admin workstation only (E-01, planned)"| MGMT
    HOME -.->|"admin workstation only (E-01, planned)"| LAB
    MGMT -.->|"syslog only (L1, planned)"| LAB
    MGMT -->|"HTTPS only (L2)"| NET
    HOME --> NET
    IOT --> NET
    GUEST --> NET
    LAB -->|"can be cut (L4)"| NET
```

Arrows show who may **start** a session. Replies return automatically because the firewall is stateful. Any path not drawn is denied and logged. The full matrix, exceptions and rationale are in [network-security-policy.md](network-security-policy.md).

## 4. Components

| Component | Hardware / software | Role | Management access |
|---|---|---|---|
| Firewall | Sophos XGS 136 running OPNsense 26.7.11 with the community NPU driver | Router and firewall for all VLANs; Unbound DNS resolver with DNSSEC; Dnsmasq DHCP for HOME, IOT and GUEST; NTP for every zone | HTTPS on VLAN 10 only, two-factor login, root disabled; serial console (micro-USB or RJ45, 38400 baud) |
| Switch | Aruba 2530-24G-PoE+ (J9773A), ArubaOS-Switch | Layer-2 VLAN switching; PoE+ for the AP; time from the firewall | SSH and HTTPS on VLAN 10 only; serial console (9600 baud) |
| Access point | Aruba AP-505, Instant 8.13 | Wireless networks for HOME (WPA3), IOT (WPA2 for older devices) and GUEST (WPA3, client isolation) | HTTPS on VLAN 10; time from the firewall |
| Hypervisor | Dell Precision 3450 SFF (Core i7-10700), Proxmox VE | Hosts lab VMs on VLAN 50 | Web interface and SSH from LAB, two-factor on every account |
| Lab uplink | TRENDnet TMO-312C pair (MoCA 2.5) | Ethernet between rooms over existing coax | Adapter admin pages, default passwords changed |
| Rack | 9U four-post open frame, 1U PDU | Physical mounting and power | — |

## 5. Physical layout

**Rack elevation** (details in [rack-layout.md](rack-layout.md)):

| Position | Device |
|---|---|
| Top of frame | Access point (PoE from the switch) |
| U9 | Switch |
| U8 | Reserved: patch or brush panel |
| U6–U7 | Shelf: firewall and MoCA adapter |
| U5 | Airflow gap |
| U2–U4 | Shelf: Proxmox host, lying flat |
| U1 | PDU |

**Switch port map:**

| Ports | Mode | Connected to |
|---|---|---|
| 1–2 | VLAN 10 untagged | Management access (admin laptop) |
| 3–4 | VLAN 50 untagged | Lab test devices |
| 20 | VLAN 10 untagged; 20, 30, 40 tagged | Access point (PoE+) |
| 21 | VLAN 50 untagged | Proxmox host |
| 24 | VLANs 10–50 tagged | Trunk to firewall Port12 |
| 5–19, 22–23, 25–28 | Disabled | Unused (25–28 are SFP) |

Unused ports are disabled rather than left on the default VLAN, and the default VLAN 1 no longer requests a DHCP address, so there's no second management path.

## 6. Traffic paths

**Internet access from a lab zone:**
client → switch access port → trunk (tagged) → firewall VLAN interface → zone rules → NAT on WAN → MoCA adapter → coax → MoCA adapter → ISP gateway → internet

**Administration:**
admin workstation on a VLAN 10 access port → switch, firewall or AP management address. Proxmox is administered from the LAB admin endpoint ([admin-endpoint.md](admin-endpoint.md)), because policy blocks MGMT from reaching LAB.

**Supporting services:** every zone uses its own gateway address on the firewall for DNS (Unbound, DNSSEC-validated) and, where the policy allows, NTP. The switch, AP and Proxmox host all take time from the firewall, which keeps log timestamps consistent once logs go to the SIEM.

## 7. Security controls by layer

| Layer | Controls |
|---|---|
| Physical | Devices stay unplugged from the network until their setup step; cables labeled at both ends; serial console for out-of-band recovery |
| Link (L2) | VLAN separation on the switch; unused ports disabled; management isolated to VLAN 10; VLAN 1 DHCP client removed |
| Network (L3/L4) | Default-deny zone rules in a fixed order on the firewall; blocks to internal networks and to the firewall itself logged; DNS and DNS-over-TLS forced to the firewall in every client zone |
| Wireless | WPA3-SAE on HOME and GUEST; guest client isolation; open "SetMeUp" network removed; enforced DHCP |
| Device hardening | Previous owner's switch configuration wiped; default SNMP read-write community removed; HTTPS-only switch management; AP moved off end-of-maintenance firmware; firewall image checksum verified and patched before configuration |
| Identity | Unique strong passwords per device; root disabled; two-factor login on Proxmox and the firewall |
| Transport between rooms | MoCA 2.5 Enhanced Privacy encryption on the coax link (compensating control for the missing point-of-entry filter, R-01) |
| Change control | Backup before and after each change; sanitized baselines in [configs/](../configs/); [sanitize-config.sh](../scripts/sanitize-config.sh) strips secrets before commit |
| Detection | Firewall block logs reviewed by hand in [triage-log.md](triage-log.md) until the SIEM is live |

## 8. Key design decisions

| Decision | Alternatives considered | Why |
|---|---|---|
| OPNsense on the XGS instead of Sophos firmware | Keep Sophos OS; buy a different firewall | Open platform with no licensing; reuses capable hardware. Accepted the one-way conversion after weighing port-testing risk ([firewall-setup.md](firewall-setup.md)) |
| Switch stays layer 2; firewall does all routing | Inter-VLAN routing on the switch | One enforcement point means one rule base to audit and one place where every crossing is logged |
| MoCA over existing coax | Drill walls for Ethernet; Wi-Fi bridge | Near-wired throughput (about 930 Mbps measured) with no construction |
| Lab built behind the ISP gateway first | Put the firewall at the perimeter on day one | Mistakes during the build can't take the household offline. Promotion is a later, planned change |
| LAB treated as "contained," not low trust | One flat trust level for lab and IOT | It holds valuable tools (the SIEM) and also hosts malware practice, so it needs both protection and isolation |
| Management on its own VLAN with no inbound sessions | Manage from HOME | Whoever controls the firewall, switch or AP controls every zone |

## 9. Target architecture

```mermaid
flowchart TB
    FW["Firewall (OPNsense)<br/>+ Suricata IDS, remote syslog"]
    SW["Switch"]
    PVE["Proxmox host<br/>RAM, storage and I350-T2 NIC upgrades"]
    SO["Security Onion sensor"]
    SIEM["Splunk · Wazuh"]
    AD["AD lab VMs<br/>DC · Windows client"]
    ATK["ATTACK VLAN<br/>Kali"]

    FW ==>|"trunk"| SW
    SW -->|"LAB"| PVE
    SW -.->|"mirror (SPAN) port"| SO
    PVE --- SIEM
    PVE --- AD
    SW -->|"new attack VLAN"| ATK
    ATK -->|"crosses the firewall:<br/>logged and inspected"| AD
    FW -.->|"syslog (L1)"| SIEM
    SW -.->|"syslog"| SIEM
```

| Workstream | What changes | Status |
|---|---|---|
| Proxmox upgrades | RAM, storage and a dual-port Intel I350-T2: one port for the mirror feed, one for the attack VLAN; nightly backups with a restore test | Hardware ordered |
| Lab migration | Domain controller, Windows client and Kali move from VirtualBox to Proxmox; the old virtual firewall is retired | Planned |
| Attack VLAN | Kali leaves LAB so attack traffic crosses the firewall, where it's logged and inspected; no zone may start sessions into it; internet off by default | Designed (policy draft) |
| SOC stack | Splunk and Wazuh on Proxmox; Security Onion on a switch mirror port; firewall and switch syslog to the SIEM (policy item L1) | Planned |
| Firewall hardening | DNS enforcement on every zone and management hardening (root disabled, two-factor) done Dec 10; IPv6 policy and Suricata IDS remain | In progress |
| Promotion | The firewall becomes the household perimeter and HOME, IOT and GUEST carry real traffic | Final step |

## 10. Constraints and accepted risks

| Item | Effect on the design | Reference |
|---|---|---|
| Switch firmware update blocked (no HPE download access) | Risk accepted for the lab; must be resolved before promotion | R-02, [risk-register.md](risk-register.md) |
| No point-of-entry MoCA filter (coax entry inaccessible) | MoCA encryption used as a compensating control | R-01 |
| MoCA signal interfering with the cable modem | Modem-side MoCA filter fitted Dec 5; one-week watch | R-08, [IR-2026-002](incidents/IR-2026-002-moca-modem-interference.md) |
| Community NPU driver on the firewall | Depends on a third-party project for port support; patched immediately and updates tracked | [firewall-setup.md](firewall-setup.md) |
| Double NAT during the lab phase | Some inbound services and IPv6 behave differently until promotion | Planned changes, section 9 |

## Related documents

[README](../README.md) · [Network security policy](network-security-policy.md) · [Verification](verification.md) · [Firewall](firewall-setup.md) · [Switch](switch-setup.md) · [Access point](access-point-setup.md) · [Proxmox](proxmox-setup.md) · [MoCA uplink](moca-uplink.md) · [Rack layout](rack-layout.md) · [Risk register](risk-register.md) · [Triage log](triage-log.md)
