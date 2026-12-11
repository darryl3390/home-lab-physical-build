# Lab Admin Endpoint (LAB-ADM01)

**Result:** an older HP laptop was wiped and rebuilt as a dedicated admin endpoint on the LAB VLAN. Admin work on the Proxmox host now happens from a machine used for nothing else, instead of a personal workstation. Completed December 10, 2026.

| | |
|---|---|
| Hardware | HP Pavilion 10 TouchSmart (AMD A4-1200, 2 GB RAM), replacement battery tested Dec 4 |
| Software | Debian 13.6 with the Xfce desktop, installed from the netinst image |
| Network | Static address on the LAB VLAN; gateway and DNS at the firewall |
| Role | Manages the Proxmox host through its web interface; doubles as the LAB client for rule tests |

## 1. Why a dedicated endpoint

The main workstation is also used for personal tasks such as browsing and gaming. Separating admin work onto its own machine limits what a compromise of the personal workstation could reach. This is the idea behind a privileged access workstation, scaled down for a home lab.

**Why LAB and not MGMT:** the Proxmox host lives in LAB, and the [network security policy](network-security-policy.md) does not let MGMT reach LAB. Putting the endpoint in LAB needs no exception. When attack VMs are built, they get their own bridge or VLAN, so a compromised VM cannot reach this endpoint.

## 2. Build

| Step | Detail |
|---|---|
| Image | Debian netinst, verified against the published SHA-512 checksum, written to USB with balenaEtcher |
| Disk | Whole disk wiped, replacing an earlier Proxmox test install |
| Network | Configured manually during install: LAB has no DHCP range, by design |
| Accounts | No root password, so root login is disabled and the named user gets sudo, matching the other lab hosts |
| Software | Desktop environment, Xfce and standard utilities only. No SSH server: the endpoint only starts connections and accepts none |
| Updates | Full upgrade after first boot; automatic security updates enabled (`unattended-upgrades`) |

**Problems and fixes**

| Symptom | Cause | Fix |
|---|---|---|
| Installer could not get an address by DHCP | LAB uses static addressing and has no DHCP range | Entered the address, gateway and DNS manually |
| Install restarted partway | The laptop was running on battery and lost power | Reinstalled from the start on mains power; power is now a pre-install checklist item |

## 3. Decision: no full-disk encryption

Full-disk encryption was considered and not adopted. Its main protection is against theft, and this endpoint never leaves the house. It would also require a passphrase at every boot, because the laptop has no TPM suitable for automatic unlock. Debian sets up encryption only at install time, so adopting it later means a reinstall. Revisit if the device is ever used off-site.

## 4. Verification

| Test | Expected | Result |
|---|---|---|
| Proxmox web interface from the endpoint | Loads; two-factor login works | Pass |
| DNS enforcement from the endpoint | Direct lookup to a public resolver refused; lookup through the gateway resolves | Pass ([verification.md](verification.md) test 9) |
