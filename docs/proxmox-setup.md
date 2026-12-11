# Dell Precision 3450 SFF with Proxmox VE (PVE01)

**Result:** a used Dell Precision 3450 SFF passed its arrival checks, received Proxmox VE with two-factor login on every account, and joined the LAB VLAN in the rack. Bringing it online exposed a firewall misconfiguration that had silently broken three of the five zones (section 5). Completed December 4–5, 2026. Upgrades for the detection stack were ordered December 8.

| | |
|---|---|
| Hardware | Dell Precision 3450 SFF: Intel Core i7-10700 (8 cores, 16 threads), 16 GB DDR4 (2 × 8 GB), 256 GB NVMe, onboard Intel NIC |
| Software | Proxmox VE, no-subscription repository, fully updated |
| Role | Hypervisor for the lab VMs and the detection stack |
| Network | Static address on the LAB VLAN (switch access port, untagged); gateway, DNS and time from the firewall |
| Access | Web interface and SSH; two-factor login on every account. Reached from the LAB admin endpoint ([admin-endpoint.md](admin-endpoint.md)), because policy blocks MGMT from LAB |
| Related risks | [R-10](risk-register.md) |

---

## 1. Arrival checks

Run within the seller's return window.

| Check | Result |
|---|---|
| CPU, memory and storage match the listing | Pass: i7-10700, 16 GB as 2 × 8 GB in dual channel (two of four slots free), 256 GB NVMe with a second M.2 slot free |
| BIOS | Version 1.4.2; no BIOS administrator password set by the previous owner |
| Virtualization | VT-x and VT for Direct I/O (VT-d) already enabled; Trusted Execution left off, as Proxmox does not use it |
| Storage mode | AHCI/NVMe, not RAID, so Linux sees the drives directly |
| Dell built-in diagnostics (quick test) | All tests passed. The results screen shows the service tag, so the photo is kept private |

## 2. Installation

| Step | Detail |
|---|---|
| Installer | Proxmox VE ISO, checksum verified, written to USB; graphical installer |
| Target disk | The 256 GB NVMe, **ext4**. ZFS was not used because its cache takes a share of RAM that a 16 GB host cannot spare |
| Hostname | `pve01.home.arpa` |
| Network | Static address on the LAB subnet; gateway and DNS at the firewall's LAB address |
| Repositories | Enterprise repositories (Proxmox and Ceph) disabled; no-subscription repository added |

The host was configured on a direct cable to the admin workstation before it moved to the rack.

## 3. Hardening

| Control | Detail |
|---|---|
| Separate admin account | A named administrator account (Proxmox VE realm, Administrator role on `/`) for daily use instead of root |
| Two-factor login | TOTP on root and on the admin account, each with recovery keys stored offline. Both logins tested |
| Time | NTP left on; the host syncs from the firewall |
| Updates before exposure | Connecting the host to the household network to fetch updates early was considered and declined; updates waited for the lab's own internet link |

**Problems and fixes**

| Symptom | Cause | Fix |
|---|---|---|
| Linux clock five hours behind | The BIOS clock was set to local time; Linux reads the hardware clock as UTC | Set the BIOS clock to UTC; `timedatectl` then showed the correct local time |
| `timedatectl set-time` refused | Automatic time sync was enabled | Fixed in the BIOS instead (the alternative is `timedatectl set-ntp false`, set the time, then re-enable) |
| Adding TOTP for root failed with "permission check failed" | Only root may change root's two-factor settings, even for another Administrator | Logged in as root to enroll root's TOTP |
| GUI Upgrade button unavailable | The upgrade console requires `root@pam` | Ran `apt update` and `apt full-upgrade` in the shell as root |

## 4. Rack placement and updates

The host moved to its switch port on the LAB VLAN on December 5. Once the firewall issue in section 5 was fixed, it reached the internet, applied all updates with `apt full-upgrade` (never plain `apt upgrade` on Proxmox), and synchronized its clock (`chronyc tracking`: leap status normal; `timedatectl`: synchronized).

## 5. Finding: VLAN parent misconfiguration

**Symptom:** in the rack, the host could not reach its gateway. Pings to the internet returned "Destination Host Unreachable" from the host itself, and the firewall's live log showed no blocks.

**Diagnosis:**
1. "Destination Host Unreachable" from the local host means the gateway's hardware address could not be resolved: a layer-2 problem, not a rule.
2. The host's route and DNS settings were correct.
3. The admin workstation on the same VLAN could reach the host, so VLAN 50 worked inside the switch.
4. `show vlan 50` on the switch showed the access port untagged and the trunk tagged, as designed.
5. That left the firewall. Its VLAN devices for IOT, GUEST and LAB were attached to the wrong parent interface instead of the trunk port. MGMT and HOME were correct.

**Fix:** all five VLAN devices set to the trunk port as parent. The host then reached the internet immediately.

**Lesson:** three zones had never passed traffic, and nothing had shown it, because LAB was the first zone with a client on it. A configuration that looks right is not verified until a client in every zone has tested it. That principle drove the zone tests in [verification.md](verification.md).

## 6. Upgrades for the detection stack (ordered Dec 8)

| Part | Purpose |
|---|---|
| 2 × 32 GB DDR4 non-ECC UDIMM | 80 GB total for Security Onion, Wazuh, Splunk and the lab VMs. All four modules run at the slowest module's speed |
| 2 TB NVMe (used, sold as 90–100% life remaining) | Dedicated VM storage in the free M.2 slot; the original drive keeps Proxmox and ISOs |
| Dual-port Intel I350-T2, low-profile | A dedicated port for the switch's mirror (Security Onion), plus a spare for the planned attack VLAN |

Notes from the selection:
- The i7-10700 does not support ECC memory, and this board takes **unbuffered** desktop modules only; registered server memory does not work.
- With a 10th-generation CPU the board supports two M.2 drives; the third slot needs an 11th-generation CPU.
- A second node was considered and deferred. Memory is the constraint, and one VM can only use one host's memory. Running the SIEM on the same host as the lab targets is accepted for now as [R-10](risk-register.md), with a dedicated security node planned before any live malware work.

**Arrival checks:** Memtest86+ overnight for the RAM; SMART wear and error counts for the SSD within its return window; both NIC ports detected (`lspci`).

## Open items

- Fit the upgrades and run the arrival checks
- Second drive as LVM-thin VM storage
- Backups: a dedicated drive and a nightly schedule, with a restore test
- Upload and checksum-verify ISOs; migrate the AD lab VMs
- WebAuthn (security key) once the host is reached by name with a trusted certificate
- BIOS update from Dell
