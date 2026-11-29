# Aruba 2530-24G-PoE+ Setup (LAB-SW01)

**Result:** a used switch was recovered from a previous owner's configuration, hardened, segmented into five VLANs with management isolated on VLAN 10, and verified. Completed November 29, 2026.

| | |
|---|---|
| Model | Aruba 2530-24G-PoE+ (J9773A) |
| Firmware | YA.16.11.0004 (upgrade deferred, risk accepted; see [risk register](risk-register.md)) |
| Role | Layer 2 access switch; all routing on the firewall |
| Access | Serial console (9600 baud), SSH and web interface on VLAN 10 only |

---

## 1. Hardware check

Before any configuration, the switch was checked over the serial console:

- Boot messages watched for errors; fans steady
- `show system`, `show version`: model and firmware recorded
- `show logging`: no hardware or power-supply errors
- `show power-over-ethernet brief`: PoE enabled with its budget listed
- Web dashboard later confirmed: PoE normal, fans normal, no port errors

## 2. Recovering from the previous owner's configuration

The switch arrived with a previous owner's manager password. Getting to a clean state took several attempts, and each failure taught something.

| Symptom | Cause | Fix |
|---|---|---|
| Console dropped to `>` and `configure` returned "Invalid input" | `>` is read-only operator mode; no operator password was set, but a manager password was | `enable` requires manager credentials |
| `enable` rejected blank and default credentials | The first factory reset had not taken effect | `show front-panel-security` confirmed Factory Reset and Clear Password were still enabled, so the buttons could work |
| Landed at a `=>` prompt | A key pressed during boot opened the Boot ROM console | Booted the primary image and kept hands off during boot |
| Reset finally took | Correct sequence: hold Reset and Clear, release Reset after about 1 second, keep holding Clear until the Test LED blinks | Switch booted to "Waiting for Speed Sense", the sign of a factory-default console |

On first boot, this firmware forced creation of manager credentials before showing a prompt.

The login banner then showed the previous owner's last successful login, which survived the reset. The configuration and passwords were gone, but the login history was not: a reminder that a factory reset is not the same as a secure wipe.

## 3. Hardening

```
configure
hostname "LAB-SW01"
password operator user-name <read-only account>
banner motd %
Authorized access only
%
time timezone -300
time daylight-time-rule continental-us-and-canada
clock set <HH:MM:SS> <MM/DD/YYYY>
crypto key generate ssh rsa bits 2048
ip ssh
no telnet-server
no snmp-server community public
spanning-tree
write memory
```

- **Separate manager and operator accounts with different passwords.** Without an operator password, anyone at the console reaches read-only mode with no login. Least privilege: the read-only credential cannot be reused to make changes.
- **Setting a password automatically disabled** TFTP-based firmware and config downloads, TR-69 remote management and the built-in TFTP server, each a path for another device on the network to change the switch.
- **Clock set** because the switch reported 1990-01-01; logs with wrong timestamps are useless to a SIEM. NTP from the firewall comes later.
- **Spanning tree enabled** to guard against switching loops.
- **Default SNMP community removed** (`no snmp-server community public`). Reviewing the saved baseline showed the factory-default community "public" with unrestricted (read-write) access: anyone reaching the management address could read and change the switch's settings. `show snmp-server` now lists no communities. Finding it came from reading the configuration, not from the setup steps, which is why every baseline gets reviewed.
- **Syntax note:** on this firmware, `banner motd` takes a single delimiter character, not a quoted string.

## 4. VLANs and ports

| Ports | Assignment |
|---|---|
| 1–2 | VLAN 10 untagged (management) |
| 3–4 | VLAN 50 untagged (lab test devices) |
| 20 | Access point: VLAN 10 untagged; 20, 30, 40 tagged |
| 21 | Proxmox host: VLAN 50 untagged |
| 24 | Uplink to firewall: VLANs 10–50 tagged |
| 5–19, 22–23, 25–28 | Disabled (25–28 are SFP fiber ports) |

```
vlan 10
   name "MGMT"
   untagged 1-2,20
   tagged 24
   ip address <management address>/24
   exit
vlan 50
   name "LAB"
   untagged 3-4,21
   tagged 24
   exit
interface 5-19,22-23,25-28 disable
write memory
```

VLANs 20, 30 and 40 follow the same pattern, tagged on ports 20 and 24.

**Management isolated to VLAN 10.** The default VLAN 1 still requested an address by DHCP. If the switch were ever plugged into a network with a DHCP server, that would open a second management path. After confirming access on VLAN 10:

```
vlan 1
   no ip address
   exit
write memory
```

On this firmware, `no ip address` works only inside the VLAN's own context, not as a one-line command.

## 5. Verification

| Test | Expected | Result |
|---|---|---|
| Laptop on port 1 (VLAN 10), static address in the management subnet: ping the switch | Replies | Pass |
| SSH and web interface on the management address | Login works | Pass |
| Same laptop, same address, moved to port 3 (VLAN 50): ping the switch | No replies | Pass: same subnet, different VLAN, no path |
| `show ip` | Only VLAN 10 has an address | Pass |

The cross-VLAN test proves separation at layer 2: the laptop and the switch shared a subnet but not a VLAN, so they could not reach each other.

**Troubleshooting note:** "connection refused" on SSH and an unreachable web page both traced back to the laptop's network settings, not the switch. The console cable and the network are separate paths; SSH and the web interface need an Ethernet connection with a static address in the management subnet.

## 6. Baseline

The running configuration was captured with `no page` and `show running-config`, saved as a dated file, sanitized with [scripts/sanitize-config.sh](../scripts/sanitize-config.sh) and committed under [configs/](../configs/). It is the reference for future change management.

## Open items

- Firmware upgrade to the newest YA.16.11 release: risk accepted for now because the vendor portal could not be accessed with a personal account; remedies and controls are in the [risk register](risk-register.md) (R-02)
- Web interface limited to HTTPS before promotion
- NTP and syslog to the firewall and SIEM
- Mirror port for Security Onion
- A VLAN for the physical test endpoint
