# Aruba AP-505 in Instant Mode (LAB-AP01)

**Result:** the access point arrived on end-of-maintenance firmware with known, unpatched vulnerabilities. It was upgraded through a narrow, temporary firewall exception, then configured with three wireless networks mapped to the HOME, IOT and GUEST VLANs. Both radios were confirmed, the open setup network was removed (risk R-09 closed), and every network was tested from a client. Completed December 6–7, 2026.

| | |
|---|---|
| Hardware | Aruba AP-505, dual radio (2.4 GHz and 5 GHz), PoE+ powered from the switch |
| Software | Aruba Instant 8.13.3.1 (arrived on 8.7.1.3) |
| Management | Fixed address on VLAN 10; Instant web interface over HTTPS; time from the firewall |
| Switch port | VLAN 10 untagged (management); VLANs 20, 30 and 40 tagged (client networks) |
| Related | [R-09](risk-register.md) (closed), exception E-02 in the [network security policy](network-security-policy.md) |

Network names are deliberately left out of this repository.

---

## 1. Arrival check (Nov 30)

| Check | Result |
|---|---|
| Power | PoE class 4 on the switch port, 16.5 W requested and allocated |
| Firmware mode | LLDP reported an Instant AP, and the open "SetMeUp" network appeared |
| Radios | 2.4 GHz seen; 5 GHz not yet visible (see section 3) |

The unconfigured AP broadcast an open setup network on the management VLAN, so it stayed unplugged except during supervised testing (R-09).

## 2. First setup

1. Joined SetMeUp and logged in with the factory credentials (on this firmware, the serial number from the label, typed exactly as printed).
2. Set a new administrator password.
3. Named the AP and the virtual controller `LAB-AP01`.
4. Gave it a fixed management address on VLAN 10, with the firewall as gateway and DNS.
5. Set the NTP server to the firewall.

## 3. Firmware: from end-of-maintenance to current

The AP arrived on **Instant 8.7.1.3**. HPE lists the 8.7 branch as end of maintenance, affected by published vulnerabilities that will not be fixed, including authenticated remote code execution in the web management interface.

Instant APs can pull firmware from Aruba's cloud image server without a support account. The first attempt failed, and the firewall log showed why: the upgrade needed **TCP/UDP 80 and 8200**, while the management VLAN may reach the internet only over HTTPS. The AP was also trying to reach internet time servers on port 123.

**Fix, without widening the management policy permanently:**
- Exception **E-02**: one logged rule allowing only the AP's address to reach the internet on ports 80 and 8200, through an alias. It is enabled only for an upgrade and disabled afterwards.
- NTP pointed at the firewall instead of opening port 123.

The upgrade then completed to **8.13.3.1**, followed by an update of the regulatory table (DRT), which defines the allowed channels and power levels. E-02 was disabled after each step.

## 4. Wireless networks

| Setting | Main (HOME) | Smart devices (IOT) | Guest (GUEST) |
|---|---|---|---|
| VLAN | 20 | 30 | 40 |
| Client addressing | Network assigned (firewall DHCP) | Network assigned | Network assigned |
| Security | WPA3-Personal (SAE) | WPA2-Personal (AES), for older smart devices | WPA3-Personal (SAE) |
| Denylisting | On, after 5 failed attempts | On | On |
| Enforce DHCP | On | On | On |
| MAC authentication | Off (addresses are easily spoofed) | Off | Off |
| Fast roaming | Off (single AP) | Off | Off |
| Access rules | Unrestricted (the firewall filters) | Unrestricted | Guest isolation, below |

**Guest isolation:** this firmware offered no per-network isolation switch, so it was built from AP access rules on the guest network, in order:
1. Allow any to the guest gateway (DNS and DHCP)
2. Deny any to the rest of the guest subnet (guests cannot reach each other)
3. Allow any to all destinations (on to the firewall, which allows internet only)

Two mistakes were caught while building this: the rules were first in the wrong order, so the final allow matched everything before the deny; and the gateway rule first used a /24 mask, which would have allowed the whole subnet. Both were fixed before testing.

**Network names** were chosen to reveal nothing about the lab, the household or which network holds the weaker devices. The networks are broadcast normally; hidden networks add no real security.

Once the networks existed, SetMeUp disappeared. **R-09 closed.**

## 5. Verification

| Test | Result |
|---|---|
| Both radios active | Pass: 5 GHz on channel 52, 2.4 GHz on channel 1 |
| Each network hands out an address in its own VLAN | Pass, after rejoining to rule out a cached connection |
| Internet on each network | Pass: 517–823 Mbps down, about 52 Mbps up (the plan's ceiling) |
| Guest clients isolated from each other | Pass: see test 4 in [verification.md](verification.md) |
| Recovery after a full power-off | Pass: all networks returned without manual steps |

## Open items

- Permanent mounting in a central location at promotion
- Captive portal or rotating passphrase for guests (later)
- mDNS repeating between HOME and IOT for casting, if the streaming device moves to IOT at promotion
