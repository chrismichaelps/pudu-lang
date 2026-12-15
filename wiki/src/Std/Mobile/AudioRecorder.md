# Std.Mobile.AudioRecorder

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/AudioRecorder.pudu`
- Layer: Mobile Audio Services (depends on `Std.Mobile.Stream`)

## Purpose

Configures the native audio session (`AUDIO_SESSION = 190`: `Ambient`, `Playback`, `Record`, `PlayAndRecord`, mix/Bluetooth flags) and records AAC audio to a temporary `.m4a` file (`AUDIO_RECORD = 191` / `View.AudioRecorded = 100`) on `AVAudioRecorder` (iOS) and `MediaRecorder` (Android).

## Factory Dispatch

`CATEGORY_CODE` (`Map[Category, UInt32]`) maps audio session categories to wire codes without `if/else if` ladders.

## Grill Log

- **Q:** What default sample rate is used when `sampleRate` is `0u32`?
  **A:** Resolved. `start` defaults `0u32` to `44100u32` Hz.

## Referenced by

[[src/Std/_MOC]]
