# Std.Mobile.Geofence

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Geofence.pudu`
- Layer: Mobile Location Services (depends on `Std.Mobile.Stream`)

## Purpose

Monitors circular geographic regions (`CLCircularRegion` on iOS, `LocationManager` proximity alerts on Android) over `GEOFENCE = 184` / `View.GeofenceEvent = 95`.

## Factory Dispatch

`CODE_TRANSITION` (`Map[UInt32, Transition]`) maps `1u32` (`Enter`) and `2u32` (`Exit`) to `Transition`.

## Grill Log

- **Q:** How is a geofence removed?
  **A:** Resolved. `remove(regionId)` sends `radiusMeters = 0u32`, which stops monitoring the matching region identifier on both hosts.

## Referenced by

[[src/Std/_MOC]]
