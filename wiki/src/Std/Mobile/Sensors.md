# Std.Mobile.Sensors

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Sensors.pudu`
- Layer: Mobile Hardware Services (depends on `Std.Mobile.Stream`)

## Purpose

Streams hardware motion and environmental sensors beyond the base accelerometer: gyroscope (milli-rad/s), magnetometer (milli-uT), barometer (Pa + relative altitude in mm), and pedometer (step count + distance in mm).

## Wire Contract

- Instruction: `SENSOR_WATCH = 157` (`kind: UInt32`, `intervalMs: UInt32`; `intervalMs == 0` stops streaming).
- Event: `SENSOR_DATA = 78` (`View.SensorRead(kindCode, x, y, z)`).
- Kind codes: `1 = Gyroscope`, `2 = Magnetometer`, `3 = Barometer`, `4 = Pedometer`.

## Factory Dispatch

`KIND_CODE` (`Map[Kind, UInt32]`) and `CODE_KIND` (`Map[UInt32, Kind]`) map sensor kinds to wire codes without `if/else if` ladders.

## Grill Log

- **Q:** Should `intervalMs == 0` stop streaming rather than adding a second opcode?
  **A:** Resolved. `intervalMs == 0` stops the named sensor cleanly; `Sensors.watch` clamps minimum interval to `10u32` ms so active watches never collide with stop (`0u32`).
- **Q:** How are 1-axis (barometer/pedometer) and 3-axis (gyro/magnetometer) readings represented?
  **A:** Resolved. All readings share `View.SensorRead(kindCode, x, y, z)` (`Int32` fixed-point units), zeroing unused axes for 1- or 2-value sensors.

## Referenced by

[[src/Std/_MOC]]
