# Std.Mobile.Geocoding

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Geocoding.pudu`
- Layer: Mobile Location Services (depends on `Std.Mobile.Stream`)

## Purpose

Provides live compass heading updates (`WATCH_HEADING = 174` / `View.Heading`), forward address geocoding (`GEOCODE = 175` / `View.Geocoded`), and reverse coordinate geocoding (`REVERSE_GEOCODE = 176` / `View.Geocoded`) on iOS (`CLLocationManager` + `CLGeocoder`) and Android (`Sensor.TYPE_ROTATION_VECTOR` + `Geocoder`).

## Grill Log

- **Q:** How are forward-geocoded coordinates formatted in `View.Geocoded`?
  **A:** Resolved. Tab-separated microdegree strings (`"latMicro\tlonMicro"`), matching `Std.Mobile.Map`.

## Referenced by

[[src/Std/_MOC]]
