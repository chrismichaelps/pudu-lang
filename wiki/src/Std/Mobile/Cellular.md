# Std.Mobile.Cellular

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Cellular.pudu`
- Layer: Mobile Hardware Services (depends on `Std.Mobile.Stream`)

## Purpose

Queries cellular radio generation (`Unknown`, `Gen2`, `Gen3`, `Gen4`, `Gen5`), carrier name, and ISO country code over `CELLULAR = 167` / `View.CellularInfo`.

## Factory Dispatch

`CODE_GEN` (`Map[UInt32, Generation]`) decodes wire generation codes without `if/else if` ladders.

## Grill Log

- **Q:** What generation code is reported on Wi-Fi-only devices or simulators?
  **A:** Resolved. Code `0u32` (`Unknown`) with empty carrier/country strings.

## Referenced by

[[src/Std/_MOC]]
