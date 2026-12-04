# Rack Layout

A 9U four-post open-frame rack on casters, depth set to its shortest setting (about 23 in), since every device is shallow. Shelves are front-mount (cantilever) and hang from the front posts only.

## Elevation

| Position | Device | Notes |
|---|---|---|
| Top of frame | Access point | Powered over PoE from the switch |
| U9 | Managed switch | Front posts, rack ears; every cable runs up to it |
| U8 | Free | Reserved for a patch or brush panel |
| U6–U7 | Shelf: firewall and MoCA adapter | Firewall sits just below the switch for a short uplink |
| U5 | Free | Airflow above the server |
| U2–U4 | Shelf (2U): Proxmox host, lying flat | Heaviest item low for stability on casters |
| U1 | PDU | Cord out the back to the wall |

Clearance was measured with the rack's printed U markings: four rack units between the server shelf floor and the shelf above leave about 3 inches of air over the server.

## Conventions

- Heavy equipment low, light equipment high.
- Power cords down one side, network cables down the other; coax away from power.
- Heavier items toward the front of cantilever shelves; rear vents kept clear.
- Every cable labeled at both ends with its source and destination port.
- Devices stay off the network until their setup step, even when racked and powered.

## Photos

| | |
|---|---|
| Rack assembled, shelves set | ![Rack assembled](images/rack/01-rack-assembled.jpg) |
| LAB-SW01 installed with device and port-map labels | ![Switch labeled](images/rack/02-switch-installed-labeled.jpg) |
| LAB-SW01 front view in the rack | ![Switch front](images/rack/03-switch-installed-front.jpg) |
