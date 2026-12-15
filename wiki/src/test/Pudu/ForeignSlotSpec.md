---
type: module
path: "@root/test/Pudu/Foreign/SlotSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Foreign Slot Tests]
---

# Foreign Slot Tests

Call the bridge directly against [[Pudu FFI C++ Fixture]] symbols. Assert scalar,
text, pointer, record and unwritten slot results, and the refusal when slot
output arrays are missing. Destroy any foreign handle created by the fixture.

## Grill Log

- **Q:** Is tail padding of a nested record covered? **A:** Yes; a mixed record whose nested member has tail padding requires the outer final member to use the platform offset.
- **Q:** Are the bridge's dispatch arguments exercised? **A:** Yes; the slot tests pass the stret, receiver, and selector arguments in the same positions as generated code.

Supply recursive record descriptors alongside the flat leaf arrays. Test a
mixed record whose nested member contains tail padding, so the outer final
member must use the platform offset.

## Resolved Grill Log for bridge arguments

The slot tests pass the bridge's stret, receiver and selector arguments, so the Objective-C dispatch path is exercised with the same argument positions as generated code.

## Referenced by

[[src/_MOC]] · [[Pudu FFI Bridge]] · [[Nested Foreign Record Delivery]]
