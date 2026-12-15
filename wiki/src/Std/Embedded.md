---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Embedded.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, embedded, hardware, mmio]
aliases: [Std Embedded]
---

# Std Embedded

## Purpose and interface

Hardware-independent descriptions of embedded peripherals, and volatile access to memory-mapped
registers.

- Descriptor types: `GpioPin`, `PinMode`, `PinPull`, `PinLevel`, `UartConfig`, `SpiMode`,
  `SpiConfig`, `I2cConfig`, `PwmConfig`, `CanFrame`.
- `type MmioReg = { address: UInt64 }`; `mmioAt(ptr)` refuses a null address.
- Volatile access: `readU8`..`readU64` and `writeU8`..`writeU64`.
- Read-modify-write: `setBits32`, `clearBits32`.
- Alignment: `isAligned(reg, alignment)`, and checked `readU16Checked`..`writeU64Checked` that refuse
  misaligned or null addresses before the access.

## Grill Log

- **Q:** Why do the checked accessors exist beside the unchecked ones?
  **A:** A misaligned or null access to a register is a fault on the target, so the checked form
  answers an error before the access, while the unchecked form is for code that has already checked
  the address once.
- **Q:** Why does the module say volatile access is no substitute for atomic synchronization?
  **A:** A volatile read or write keeps the compiler from removing the access, but it does not order
  it against other threads. That needs the atomic operations in `Std.C.Stdatomic`.

## Referenced by

[[Standard Library]]
