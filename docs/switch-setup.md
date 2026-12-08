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

## 7. HTTPS-only web management (Nov 30, 2026)

Change: replace plain-HTTP web management with HTTPS using a self-signed certificate, then turn HTTP off. Closes risk R-03.

```
configure terminal
crypto pki identity-profile LAB-SW01 subject
   (prompts: common name LAB-SW01, country US; other fields skipped)
crypto pki enroll-self-signed certificate-name LAB-SW01-web valid-start 11/30/2026 valid-end 11/30/2031
show crypto pki local-certificate
web-management ssl
   (tested HTTPS login before the next step)
no web-management plaintext
write memory
```

**What went wrong and how it was fixed**

| Symptom | Cause | Fix |
|---|---|---|
| `crypto pki identity-profile LAB-SW01 subject common-name LAB-SW01` returned "incomplete input" | This firmware collects the subject fields through prompts, not on the command line | Ended the command at `subject` and answered the prompts |
| The first certificate was already expired | The switch clock had reset to its 1990 default after being powered off for racking, and the certificate took its dates from the clock | Set the time zone and clock, removed the certificate, recreated the identity profile and re-enrolled with explicit validity dates |
| "Identity profile or subject must be present" on re-enroll | Removing the certificate also cleared the identity profile | Recreated the profile, then enrolled |
| Chrome showed ERR_INTERNET_DISCONNECTED; Safari worked | Wi-Fi was off and the Ethernet port had no router, so Chrome treated the Mac as offline and never tried the local address | Turned Wi-Fi back on; Ethernet stays on the management subnet |

**Verification**

| Test | Expected | Result |
|---|---|---|
| `show crypto pki local-certificate` | LAB-SW01-web installed, valid from Nov 30, 2026 | Pass |
| `https://` to the management address | Certificate warning (self-signed), then login | Pass |
| `http://` to the management address | No response | Pass |
| Running configuration | `no web-management` and `web-management ssl` present | Pass |

Baseline after the change: [LAB-SW01-baseline-2026-11-30.txt](../configs/switch/LAB-SW01-baseline-2026-11-30.txt). Compared with the Nov 29 baseline, the only difference is the two web-management lines.

**Follow-up:** the clock does not survive a power loss. Until NTP from the firewall is in place, check `show time` after any power cycle; a wrong clock breaks certificate validity and log timestamps.

## 8. Trunk to the firewall, default gateway and time (Dec 3, 2026)

- **Trunk:** port 24 connects to the firewall's trunk port and carries VLANs 10–50 tagged. It came up at 1000FDx, and the switch reached the firewall's management address over VLAN 10 in 3 ms.
- **Default gateway:** set to the firewall's management address, so the switch can reach services beyond VLAN 10, such as syslog later.
- **SNTP:** the switch now asks the firewall for the time (`timesync sntp`, `sntp unicast`, one server at priority 1). `show sntp` confirms the configuration. Sync was confirmed on Dec 5 once the firewall's WAN came online (`show sntp statistics`: 12 replies received, none dropped; `show time` correct). On Dec 6 the poll interval was shortened to 60 seconds (`sntp 60`), so the clock corrects itself within a minute of the firewall coming up after a power-on; a full cold-start test on Dec 7 passed without manual steps. Baseline: [LAB-SW01-baseline-2026-12-08.txt](../configs/switch/LAB-SW01-baseline-2026-12-08.txt); the only change from Dec 3 is the `sntp 60` line.

```
configure terminal
ip default-gateway <firewall management address>
timesync sntp
sntp unicast
sntp server priority 1 <firewall management address>
write memory
```

Baseline after the change: [LAB-SW01-baseline-2026-12-03.txt](../configs/switch/LAB-SW01-baseline-2026-12-03.txt). Compared with the Nov 30 baseline, the only differences are the three SNTP lines and the default gateway.

## Open items

- Firmware upgrade to the newest YA.16.11 release: an HPE support case (Nov 29 to Dec 2) closed with no download access, and AOS-Switch has no free cloud update path. Risk accepted for the lab; before promotion, obtain the firmware legitimately or replace the switch ([R-02](risk-register.md))
- Syslog to the SIEM
- Mirror port for Security Onion
- A VLAN for the physical test endpoint

## Evidence

Screenshots captured during setup. Management addresses and browser tabs are cropped out.

| Step | Screenshot |
|---|---|
| Recovery settings checked before the reset | ![Front-panel security](images/switch/01-front-panel-security-before-reset.png) |
| Boot ROM version recorded | ![Boot ROM](images/switch/02-boot-rom-version.png) |
| Factory-default boot after a successful reset | ![Factory default boot](images/switch/03-factory-default-boot.png) |
| Manager credentials forced on first boot | ![Credentials prompt](images/switch/04-manager-credentials-prompt.png) |
| TFTP and TR-69 disabled automatically once a password was set | ![TFTP disabled](images/switch/05-tftp-tr69-auto-disabled.png) |
| Web dashboard: PoE, fans and ports healthy, no intrusion events | ![Dashboard status](images/switch/06-web-dashboard-status.jpg) |
| Web dashboard: CPU, memory, zero TX drops and RX errors | ![Dashboard health](images/switch/07-web-dashboard-health.jpg) |
| Sanitizer run on the baseline: no secrets found | ![Sanitizer](images/switch/08-sanitizer-no-secrets.png) |
