# Std.Mobile.Torch

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Torch.pudu`
- Layer: Mobile Hardware Services (depends on `Std.Mobile.Stream`)

## Purpose

Controls the rear camera LED torch on/off and brightness permille (`0..1000`) via `AVCaptureDevice` (iOS) and `CameraManager.setTorchMode` (Android) over `TORCH = 181`.

## Grill Log

- **Q:** What happens when `levelPermille` exceeds `1000u32`?
  **A:** Resolved. `setLevel` clamps to `1000u32`; `levelPermille == 0u32` turns the torch off cleanly.

## Referenced by

[[src/Std/_MOC]]
