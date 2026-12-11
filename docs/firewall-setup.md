# Sophos XGS 136 with OPNsense (FW01)

**Result:** a used Sophos XGS 136 was checked on arrival, converted to OPNsense with a community driver for its front ports, patched, verified port by port, and placed at the centre of the lab: five VLAN gateways on a single trunk to the switch, management moved onto VLAN 10, and default-deny rules for every zone, written from the lab's [network security policy](network-security-policy.md). Completed December 3, 2026; updated through December 10 with a VLAN fix found during the first client tests, patches and a driver update, management hardening (root disabled, two-factor login), an access point exception, DNS enforcement on every client zone and full zone verification (section 8).

| | |
|---|---|
| Hardware | Sophos XGS 136: x86 host plus a Marvell ARMADA network coprocessor that owns the 12 copper and 2 SFP front ports |
| Software | OPNsense 26.7.11 with the community `os-xgs-npu` driver v0.2.0-alpha.3.1 ([npuforge](https://npuforge.org)) |
| Role | Perimeter firewall and router for all lab VLANs; DNS resolver, DHCP and NTP for the zones |
| Access | Web interface on VLAN 10 only (HTTPS, self-signed certificate), named admin account with two-factor login, root disabled; serial console over micro-USB or the RJ45 console port |
| Related risks | [R-04, R-06](risk-register.md) |
| Results | [verification.md](verification.md) |

---

## 1. Arrival checks

The unit was tested under its original Sophos firmware before anything was changed.

| Check | Result |
|---|---|
| Physical condition, power, fans, status LEDs | Pass |
| Web interface on the default LAN port | Loaded the factory "Welcome to Sophos Firewall" screen: unregistered, no previous owner's configuration. Setup wizard deliberately not run, so the serial number was never registered to an account |
| Serial console | Pass on the micro-USB console port at 38400 baud. The RJ45 console port with a USB-C console cable produced no output at first; it was later confirmed working (Dec 8–10), so the first attempt was a connection error |
| Firmware recorded | SFOS 21.5.0 (model and version recorded; serial number kept private) |
| Port link lights | Ports 1–2 linked. Ports 3 and up stayed dark, most likely because the factory configuration enables only the default LAN and WAN ports |

## 2. Decision: replace the vendor firmware

The OPNsense install permanently erases the Sophos firmware, and the driver project states there is no way back. At this point ports 3 and up were still unverified.

Three options were weighed: test the remaining ports under Sophos first (which risked forcing account registration), install and test afterwards, or ask the seller about returns after an OS change. The decision was to **install and test immediately afterwards**, accepting that a return would become harder. The rationale and controls are recorded in the risk register under R-04.

**Supply-chain control:** the image came from the driver project's published release and was verified against its published SHA-256 checksum before installation (R-06).

## 3. Installation

| Step | Detail |
|---|---|
| Write the image | balenaEtcher, using the compressed `.img.xz` exactly as downloaded |
| Boot from USB | Appliance boots the stick automatically when inserted before power-on |
| Installer | ZFS, stripe, internal disk; root password set during install |
| First boot | Driver built against the running kernel; front ports assigned automatically by their chassis names |

**Problems and fixes**

| Symptom | Cause | Fix |
|---|---|---|
| Appliance booted the Sophos firmware with the stick inserted | The image had been extracted before writing, so the stick was not bootable | Rewrote the compressed image with Etcher, as the project's guide specifies |
| Stick still ignored | That USB port was not first in the boot order | Moved the stick to the other port and set USB first in the BIOS boot order |
| Serial console disappeared on every reboot | The micro-USB console is powered by the appliance and resets with it | Reconnected after each restart; the installer boots unattended, so no keypress was needed |
| `screen` reported "could not find a PTY", then "line in use" | A stale session and a lock file held the port | Closed the stale session and used the built-in `cu` utility |

## 4. First configuration

Order mattered. The installer's default LAN address sits in the same range as the ISP gateway's network, so the LAN was readdressed from the console **before** the WAN was connected. Doing it the other way round would have put the same subnet on both sides of the firewall.

1. **LAN readdressed** to the management VLAN's gateway address, with a new self-signed web certificate.
2. **WAN connected** to the ISP gateway (DHCP). The firewall sits behind the ISP router during the lab phase.
3. **Patched immediately.** The driver project warns that its images ship a PHP build that predates the fix for the PHP2Shell vulnerabilities (CVE-2026-109618 and CVE-2026-109619). The firewall was updated from the console before any further configuration; `php -v` afterwards reported 8.5.13, past the fixed 8.5.12.
4. **Ports verified.** All 12 copper ports linked and passed traffic; the XGS overview page showed the coprocessor attached, health normal and hardware offload active. The two SFP ports were not tested (no modules on hand).
5. **Setup wizard:**
   - Hostname and the `home.arpa` domain, reserved for home networks.
   - Local recursive resolver, rather than the ISP's DNS servers. DNSSEC support and Harden DNSSEC Data are both enabled, confirmed in the saved configuration.
   - "Block private networks" turned off on the WAN only, because the WAN itself sits on the ISP router's private network.
6. **Automatic problem reports to the driver project declined.** Any bug reports will be sent by hand, after removing identifying details.

## 5. VLAN trunk and management cutover

All five VLANs reach the switch over one tagged trunk, from firewall Port12 to switch port 24. Moving management onto that trunk meant moving the network the administrator was connected through, so the work was split into two phases to avoid a lockout.

**Phase 1: build while still connected**
- Port12 removed from the default LAN bridge and used as the trunk parent.
- VLANs 10, 20, 30, 40 and 50 created on Port12. (The first client tests on Dec 5 showed that three of these had ended up on the wrong parent interface; see section 8.)
- HOME, IOT, GUEST and LAB assigned as interfaces with static gateway addresses. VLAN 10 was left unassigned, because its address was still in use on the old LAN.

**Phase 2: cutover**
1. Trunk cable connected; switch port 24 confirmed up at 1000FDx.
2. The LAN interface (management) moved from the bridge to VLAN 10, keeping its address and the built-in anti-lockout rule.
3. Workstation moved to an untagged VLAN 10 port on the switch.
4. A console rollback was prepared in advance (reassign LAN to the bridge from the console menu); it was not needed.

**Verification:** the switch reached the firewall's management address over VLAN 10 in 3 ms, and the web interface loaded from the switch's management port. The unused LAN bridge was then removed.

## 6. Firewall rules

Rules were written directly from the access matrix in the [network security policy](network-security-policy.md). Every zone follows the same ordered pattern, so the rule base is predictable and easy to audit:

1. Allow DNS (and, where needed, NTP) to the zone's own gateway address.
2. Zone-specific allows: HOME may start sessions to IOT for casting and control.
3. Block, and log, anything destined for internal networks (an alias covering every lab VLAN and the ISP router's network).
4. Block, and log, anything destined for the firewall itself.
5. Allow everything that is not internal, which is the internet.

| Zone | Internet | Other zones | Notes |
|---|---|---|---|
| MGMT | HTTPS only, for updates | Blocked | Default "allow LAN to any" rules disabled; anti-lockout rule kept; ping to the gateway allowed (echo request only) |
| HOME | Allowed | IOT only | Admin-workstation exception (E-01) reserved, added once the workstation has a fixed HOME address |
| IOT | Allowed | Blocked | No inbound sessions from any zone |
| GUEST | Allowed | Blocked | DNS only; no NTP |
| LAB | Allowed, on a rule that can be disabled with one click during malware exercises | Blocked | Treated as hostile |

**Review caught three mistakes before they were applied:**
- An internet rule was missing its invert flag. It read "allow to internal" instead of "allow to everything except internal", which would have left that zone with no internet access.
- Twice, a time rule pointed at the wrong zone's gateway (LAN and LAB differ by one letter).

All three were found by reading each zone's rule list against the policy before clicking Apply. A configuration backup was taken before the rule work and again after it.

## 7. Supporting services

| Service | Configuration |
|---|---|
| DNS | Unbound recursive resolver answering on each zone's gateway with DNSSEC validation (support and hardening both on) |
| DHCP | Dnsmasq for HOME, IOT and GUEST, with a pool in each zone above a reserved block for fixed devices. Dnsmasq's own DNS is disabled (port 0) so it does not clash with Unbound. MGMT and LAB use static addressing |
| NTP | The firewall serves time to the zones. The switch, access point and Proxmox host all sync from it; switch sync confirmed Dec 5, which ended the switch's clock resetting after a power loss |

## 8. Changes after go-live (Dec 5–10, 2026)

**Finding: VLAN parent misconfiguration (Dec 5).** When the first client joined LAB (the Proxmox host), it could not reach its gateway: "Destination Host Unreachable" from the host itself, and no blocks in the firewall log. The switch showed VLAN 50 correctly, which placed the fault on the firewall. The VLAN devices for IOT, GUEST and LAB were attached to the wrong parent interface instead of the trunk port, so those three zones could never have passed traffic. All five now use the trunk. The full diagnosis is in [proxmox-setup.md](proxmox-setup.md#5-finding-vlan-parent-misconfiguration). It had gone unnoticed because no zone except MGMT had a client yet.

**Patch (Dec 5).** Updated to OPNsense 26.7.10, which fixes a Dnsmasq vulnerability. Dnsmasq serves DHCP on three zones.

**Management hardening (Dec 5–10).** A named admin account is used for all work and root is disabled. On Dec 8 the console login failed: with root disabled, the admin account had no login shell, so it could not sign in at the serial console. Giving it a login shell fixed this; rollback through the ZFS boot menu needs no login at all. On Dec 10 two-factor login was enabled: a Local + TOTP authentication server is the only login source for the web interface. It was verified with the built-in access tester and a fresh browser session (password alone denied, password plus code accepted). The serial console stays password-only as the recovery path.

**Exception E-02 (Dec 6).** The access point's cloud firmware upgrade needed TCP/UDP 80 and 8200, which the HTTPS-only management rule blocks. A logged rule allows only the access point's address on those ports, through an alias, and stays disabled except during an upgrade. See [access-point-setup.md](access-point-setup.md#3-firmware-from-end-of-maintenance-to-current).

**GUEST DNS enforcement (Dec 7).** A Reject rule with logging, placed above the guest internet rule, blocks DNS (53) and DNS over TLS (853) to anything but the firewall, using an alias. Guests can no longer bypass the firewall's resolver with their own. DNS over HTTPS uses port 443 and needs DNS blocklists instead. The rule was placed above the internet allow because rules are evaluated top-down and the first match wins.

**IPv6 check (Dec 7).** The WAN receives IPv6 from the ISP, but IPv6 is off on GUEST and its clients hold only link-local addresses, so no IPv6 path bypasses the IPv4 rules.

**Driver and OPNsense update (Dec 10).** Handled as one maintenance window, in two separate steps so any fault could be traced to one change:

| Step | Change | Safeguard | Result |
|---|---|---|---|
| 1 | `os-xgs-npu` driver v0.2.0-alpha.2 to alpha.3.1. The release fixes a coprocessor panic reported on another XGS 136 and adds automatic driver rebuilds after OPNsense kernel updates | ZFS boot-environment snapshot and a configuration backup first | Rebuilt for the running kernel in under three minutes; clean reboot, no console errors, coprocessor healthy |
| 2 | OPNsense 26.7.10_2 to 26.7.11: 70 packages including base and kernel | A second snapshot and backup | The driver rebuilt itself for the new kernel during the update, before the automatic reboot. Back in about four minutes; the driver's kernel stamp matched the booted kernel |

After each step: internet from every zone, wireless addresses on every network, switch and access point reachable, exception E-02 still disabled. Both snapshots are kept for a few days as rollback points.

**DNS enforcement on every client zone (Dec 10).** The GUEST rule was repeated on HOME, IOT and LAB, each placed above its zone's internet rule. Tested from a client in each zone: a direct lookup to a public resolver is refused and logged, and the same lookup through the zone gateway resolves. See [verification.md](verification.md) test 9.

## Verification summary

| Test | Expected | Result |
|---|---|---|
| Image checksum | Matches the published SHA-256 | Pass |
| PHP version after update | 8.5.12 or later | Pass (8.5.13) |
| Copper ports 1–12 | Link and traffic on each | Pass |
| Trunk to switch | Port up at 1000FDx | Pass |
| Switch to firewall over VLAN 10 | Ping replies | Pass |
| Web interface from VLAN 10 after rules applied | Loads | Pass |
| Per-zone rule tests from client devices | Allowed flows work; blocked flows fail and are logged | Pass, Dec 6–10: ten tests, all passed ([verification.md](verification.md)) |
| Two-factor login | Password alone denied; password plus code accepted | Pass, Dec 10 |
| Driver and OPNsense update | Driver built for the booted kernel; all zones working | Pass, Dec 10 |

## Open items

- Admin-workstation exception E-01
- No-log rules for known noise (NetBIOS, IGMP, mDNS) before logs go to the SIEM
- Syslog from the firewall and switch to the SIEM (policy item L1); Suricata IDS
- Traffic shaping (FQ-CoDel) at promotion, when the connection is shared
- SFP port test when modules are available
