# Std.Mobile.Geofence

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Geofence.pudu`
- Layer: Mobile Location Services (depends on `Std.Mobile.Stream`)

## Purpose

Monitors circular geographic regions (`CLCircularRegion` on iOS, `LocationManager` proximity alerts on Android) over `GEOFENCE = 184` / `View.GeofenceEvent = 95`.

## Android host and refusals

The Android side is [[PuduFence]], a broadcast receiver declared in the manifest and not exported. A refusal is sent with tag 0, since a region has no tag, and the region's identifier as the subject. `NotAllowed` answers a region watched without precise location, or one the system refuses with a security error. `Unsupported` answers a device with no location service. `Declined` answers a region the system rejects with an argument error. Entries and leavings arrive as `GeofenceEvent` (95).

The flags word has two bits. Bit 0 (value 1) reports entries. Bit 1 (value 2) reports leavings. A region reports only the directions its flags ask for, and a radius of 0 removes the region.

## Factory Dispatch

`CODE_TRANSITION` (`Map[UInt32, Transition]`) maps `1u32` (`Enter`) and `2u32` (`Exit`) to `Transition`.

## Grill Log

- **Q:** How is a geofence removed?
  **A:** Resolved. `remove(regionId)` sends `radiusMeters = 0u32`, which stops monitoring the matching region identifier on both hosts.
- **Q:** Why does a refused region answer through the unavailable event? **A:** Resolved 2026-12-24. A region that cannot be watched reports `Unavailable` rather than failing silently, so the program can tell a missing permission or service from a region that was accepted. See [[Std Mobile Unavailable]].

## Referenced by

[[src/Std/_MOC]]
