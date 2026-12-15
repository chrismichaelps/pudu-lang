---
type: module
path: "@root/lib/Std/Mobile/Spring.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, native, ui, animation]
aliases: [Std Mobile Spring]
---

# Std Mobile Spring

## Purpose and interface

Pure damped harmonic spring physics solver for [[Pudu Native]] 120 Hz GPU-composited animations. Designed to pair with hardware vsync ticks (`View.Tick`) and zero-layout GPU layer instructions (`Stream.transform`, `Stream.opacity`).

Exports:
- `Config`: `{ stiffness: Float64, damping: Float64, mass: Float64, precision: Float64 }`
- `State`: `{ value: Float64, velocity: Float64, target: Float64 }`
- Presets: `snappy()`, `bouncy()`, `gentle()`, `stiff()`
- `at(value: Float64) -> State`: settled spring at `value`
- `retarget(state: &State, target: Float64) -> State`: redirects an in-flight spring while preserving velocity for interruptible gestures
- `step(state: &State, config: &Config, dtSeconds: Float64) -> State`: advances the spring using sub-stepped semi-implicit Euler integration (clamped to <= 1/120 s per substep for numerical stability) and snaps cleanly to `target` once within `precision`
- `settled(state: &State, config: &Config) -> Bool`: whether position and velocity are both within `precision`
- `milli(value: Float64) -> Int32`: rounds a `Float64` into fixed-point milli-units for `Stream.transform`
- `permille(value: Float64) -> UInt32`: clamps `0.0..1.0` into `0u32..1000u32` for `Stream.opacity`
- `type Curve = Linear | EaseIn | EaseOut | EaseInOut`: timing curve kinds for `ease`.
- `type Extrapolate = Extend | Clamp | Identity`: how `interpolate` behaves outside its input range.
- `type DecayState = { value: Float64, velocity: Float64 }`: live state of an inertial decay animation.
- `ease(curve: Curve, t: Float64) -> Float64`: evaluates `curve` at progress `t`, clamped to `[0.0, 1.0]`.
- `interpolate(value: Float64, inMin: Float64, inMax: Float64, outMin: Float64, outMax: Float64, mode: Extrapolate) -> Float64`: maps `value` from `[inMin, inMax]` to `[outMin, outMax]`, extrapolating outside the input range according to `mode`.
- `stepDecay(state: &DecayState, deceleration: Float64, dtSeconds: Float64, precision: Float64) -> DecayState`: advances an inertial decay, snapping velocity to `0.0` once it is within `precision`.

## Invariants

- Pure and deterministic: zero allocations beyond the returned `State` record, zero platform calls.
- Sub-stepping guarantees stability across arbitrary frame deltas (e.g. a 100 ms hitch is integrated in <= 8.33 ms slices rather than exploding).
- Once `settled`, `step` returns exact `{ value: target, velocity: 0.0, target: target }`.

## Negative Logic

- No timers or display-link ownership; the host delivers `dt` and the caller drives `step`.
- No NaN or negative `dt` propagation; non-positive `dtSeconds` returns the current state unchanged.

## Dependencies and consumers

Depends only on core arithmetic and integer conversion. Consumed by mobile applications animating GPU transforms and opacity through [[Std Mobile Stream]].

## Grill Log

- **Q:** Why semi-implicit Euler with 120 Hz sub-stepping instead of a closed-form analytical solver? **A:** Sub-stepped semi-implicit Euler handles arbitrary stiffness/damping regimes (underdamped, critically damped, overdamped) with one tiny branchless loop, zero transcendental calls (`exp`/`cos`/`sin`) per frame, and exact velocity preservation on mid-flight retargeting.
- **Q:** Why fixed-point milli-units (`Int32`) and permille (`UInt32`) for `Stream.transform` / `Stream.opacity`? **A:** Keeps the view stream 100% 32-bit little-endian integer words with zero IEEE-754 NaN/subnormal edge cases across C11/ObjC/JNI.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile Stream]] · [[iOS Host Adapter]]
