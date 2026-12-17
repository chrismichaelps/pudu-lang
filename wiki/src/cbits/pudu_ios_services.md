---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_services.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, network, files, reminders]
aliases: [iOS Services Header]
---

# iOS Services Header

## Purpose and interface

Native iOS handlers for three services: detailed network inspection (opcode 203), background file
download and upload (opcodes 204 and 205), and reminders through the platform's event store
(opcodes 206 to 208).

The header includes the event and stream headers of the iOS host and the platform's network,
foundation and event frameworks. It also defines a helper, `pudu_local_ipv4`, that walks the
system's interface list. The helper reports the local IPv4 address and whether Wi-Fi, cellular and
VPN interfaces are present.

The Android counterpart is [[Android Host]], which provides the same services under its own
event codes.

## Grill Log

- **Q:** Why does network inspection read the interface list directly? **A:** The local address and the interface kinds are read from the system at the time of the request.
- **Q:** Why are reminders handled by opcode? **A:** Each reminder operation has its own opcode, so the program names the exact operation it wants.

## Referenced by

[[iOS Host Adapter]]
