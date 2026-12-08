# Event Triage Log

Notable firewall events reviewed by hand until the SIEM takes over. Each event is triaged by source, destination and port, the rule that matched, and context, then closed as benign or escalated to an incident report in [incidents/](incidents/).

Routine blocked traffic is not logged here; the firewall keeps the raw logs. This log records events that were investigated.

| Date | Observation | Analysis | Verdict | Follow-up |
|---|---|---|---|---|
| Dec 7, 2026 | Sudden burst of blocked connections from a phone to a device on the household network on TCP 7000, alongside UDP 5353 traffic | TCP 7000 is AirPlay; UDP 5353 is mDNS discovery, which AirPlay uses first. A phone on a lab network was trying to cast to the streaming device on the household network. Apple devices retry rapidly across several ports, so one attempt produced dozens of log entries. Blocked by the zone rule that protects the household network | Benign: expected behaviour from an owned device, correctly blocked | At promotion, place the streaming device on IOT and add mDNS repeating between HOME and IOT (policy open question). Baseline AirPlay and mDNS noise in the SIEM |
