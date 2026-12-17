# Std.Mobile.Diagnostics

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Diagnostics.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Queries native device thermal state (`Nominal | Fair | Serious | Critical`), free disk space (MB), and total physical RAM (MB) over `DIAG_QUERY = 192` / `View.DiagReport = 101`.

## Factory Dispatch

`CODE_THERMAL` (`Map[UInt32, Thermal]`) decodes wire thermal codes without `if/else if` ladders.

## Grill Log

- **Q:** Why report disk and memory in megabytes inside the payload string?
  **A:** Resolved. Integer megabytes avoid 32-bit overflow on 1 TB devices while keeping the wire payload compact and human-readable (`"freeDiskMb\ttotalRamMb"`).

## Referenced by

[[src/Std/_MOC]]
