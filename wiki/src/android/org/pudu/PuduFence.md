---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduFence.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, geofence, location]
aliases: [Android Fence]
---

# PuduFence

## Purpose and interface

Circular geographic regions on the Android host, watched through the platform's proximity alert service. Its receiver is declared in the application manifest and is not exported, so only the platform can send it an entry or leave report. The program side is [[Std Mobile Geofence]], whose `GEOFENCE = 184` request reaches this class through [[PuduBridge]].

```java
final class PuduFence extends BroadcastReceiver
static void watch(lat, lon, radius, flags, id)
```

`watch` takes the latitude and longitude of the centre, the radius in metres, a flags word and the region's id.

## Behaviour

- `watch` first removes any earlier region with the same id.
- A radius of 0 only removes. Any other radius adds the region to the platform's proximity alert service.
- Monitoring needs precise location. Without that permission, `watch` answers `NotAllowed` through [[PuduRefusal]] for the geofence request.
- With no location service on the device, `watch` answers `Unsupported` through [[PuduRefusal]].
- A platform that rejects the arguments with an error answers `Declined`. A platform security error answers `NotAllowed`.
- Each refusal carries tag 0 and the region's id as the subject.
- When the device enters the region, the receiver reports detail 1. When it leaves, the receiver reports detail 2. Each direction is reported only when the flags asked for it. Reports go through [[PuduLater]] as GEOFENCE_EVENT (95).
- The pending intent names this receiver explicitly. Its data address carries the region id, so two regions never share one pending intent. The intent is mutable, because the platform writes the direction into it when it fires.

## Facts

- A device that is already inside a region when the region is added reports entering soon after the add.
- Regions do not survive a restart of the device.
- While the application is not in front, the system needs the location-always permission, which [[PuduPermission]] requests.

## Invariants

- One region exists for each id. A second `watch` with the same id replaces the first.
- Each region has its own pending intent, because its data address is unique to its id.
- The receiver is never exported.

## Negative Logic

- No region without a radius. A radius of 0 removes and adds nothing.
- No report for a direction the flags did not ask for.
- No answer from the receiver to the program directly. Every report goes through [[PuduLater]].

## Dependencies and consumers

Depends on the platform's proximity alert service, `PendingIntent`, the manifest entry of the receiver, [[PuduLater]] and [[PuduRefusal]]. Location permission is read from [[PuduPermission]]. Called by [[PuduBridge]]. Program side: [[Std Mobile Geofence]]. Refusals are decoded by [[Std Mobile Unavailable]].

## Resolved Grill Log

Resolved 2026-12-24, refs #1301.

- **Q:** Why an explicit receiver with a region id in the data address? **A:** An implicit intent could reach any receiver that matches it. Naming the receiver keeps the intent inside the application, and the id in the address gives each region its own intent, so the platform keeps both when two regions are watched.
- **Q:** Why is the pending intent mutable? **A:** The platform writes the direction into the intent when the region fires. An immutable intent cannot take that write.
- **Q:** Why does the receiver not start the program? **A:** A background receiver cannot open an activity. The report waits in [[PuduLater]] until the program starts.

## Referenced by

[[src/android/_MOC]] · [[PuduBridge]] · [[PuduLater]] · [[PuduRefusal]] · [[PuduPermission]] · [[Std Mobile Geofence]] · [[Std Mobile Unavailable]]
