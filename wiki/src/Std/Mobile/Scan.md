# Std.Mobile.Scan

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Scan.pudu`
- Layer: Mobile Hardware Services (depends on `Std.Mobile.Stream`)

## Purpose

Opens the native camera barcode and QR code scanner for a selected set of symbologies and delivers the scanned payload via `View.Scanned(tag, payload)`.

## Wire Contract

- Instruction: `SCAN_CODE = 158` (`tag: UInt32`, `formatsMask: UInt32`).
- Event: `SCANNED = 79` (`View.Scanned(tag, payload)`; empty string when cancelled or camera unavailable).
- Bitmask bits: `0 = Qr`, `1 = Ean13`, `2 = Ean8`, `3 = Code128`, `4 = Pdf417`, `5 = Aztec`, `6 = DataMatrix`.

## Factory Dispatch

`FORMAT_BIT` (`Map[Format, UInt32]`) maps each `Format` variant to its bitmask constant.

## Grill Log

- **Q:** What should `scan(out, tag, [])` send?
  **A:** Resolved. An empty list defaults to `ALL_FORMATS` (`0x7Fu32`) so callers cannot accidentally request a scanner that accepts nothing.

## Referenced by

[[src/Std/_MOC]]
