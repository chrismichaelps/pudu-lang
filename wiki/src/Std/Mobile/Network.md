---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Network.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, network, unstable]
aliases: [Std Mobile Network]
---

# Std Mobile Network

## Purpose and interface

Connectivity state of a mobile device. Marked `@unstable("mobile")`.

- `type Transport = Offline | Wifi | Cellular | Ethernet | Vpn`.
- `type Details = { transport, isConnected, isMetered, isVpn, isAirplane, ipAddress }`.
- `query(reported) -> Bytes`: answered by `View.NetDetails`.
- `parse(flags, ipAddress) -> Details`: the low three bits give the transport (0 to 4, any other value
  is `Offline`); bit 3 connected, bit 4 metered, bit 5 VPN, bit 6 airplane mode.

## Grill Log

- **Q:** Why does an unknown transport code read as `Offline`?
  **A:** A code this build does not name is treated as no usable transport, so the program never
  reports a connection type it cannot identify.

## Referenced by

Std Mobile
