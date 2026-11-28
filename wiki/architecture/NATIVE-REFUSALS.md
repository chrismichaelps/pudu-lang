---
type: architecture
tags: [architecture, backend, native, audit]
aliases: [Native Refusal Audit]
---
# Native Refusal Audit

## Purpose and scope

The coverage ledger in [[Native Emission Coverage]] counts an area complete.
An explicit refusal is the other half of that claim: a typed E6001 refusal is
an honest boundary, but a refusal a checked program can still reach inside an
area the ledger calls implemented would make the count a claim the compiler
cannot keep. This page compares every explicit refusal branch in the native
compilation path with the ledger, so the two are read together.

The audited surface is the native path's own refusals:

- The frame emitter under `packages/pudu/v0.1/src/Pudu/Backend/Emit/`: a
  `FrameFault` branch, which the native compiler turns into an E6001 refusal.
- The native lowering under `packages/pudu/v0.1/src/Pudu/Compiler/Lower/`
  and `Lower.hs`: a `halt`, a `refuse` and a `nativeRefusal` branch, each
  carrying an E6001 refusal.
- The native runtime's internal frame checks and the host and toolchain
  failures are not audited here. A runtime invariant abort is not a refusal
  of a checked program, and a toolchain failure is not a language boundary.

## Method

`scripts/native-refusals.mjs` scans those sources for refusal branches and
records each branch's site, kind and message. The inventory below is
generated from that scan, and the script compares it with the sources, so a
new refusal branch fails the check until this page records it. The comparison
table is checked the same way: every site with a refusal branch names the
ledger area that owns it, every named site still has branches, and every
named area exists in the coverage ledger.

## Refusal inventory

<!-- native-refusals:inventory:start -->
| Site | Kind | Branches | Message |
| --- | --- | --- | --- |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Export.hs | emitter | 1 | an exported function parameter C cannot pass |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Export.hs | emitter | 1 | an exported function returning a value C cannot receive: ' |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Export.hs | emitter | 1 | an exported function whose Result payload C cannot receive: ' |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Export.hs | emitter | 1 | the exported function ' |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame.hs | emitter | 1 | a frame entry with parameters |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame.hs | emitter | 1 | a missing or ambiguous frame entry |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | a direct body calling a function on the heap path |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | a direct body calling through a function value |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | a raw release of a value without an owned carrier |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | a variant switch without an aggregate subject |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | an invalid variant switch table |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | an unknown frame block target |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | an unknown generated frame callee |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | an unrepresented frame print value |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | an unrepresented frame return type |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | emitter | 1 | duplicate frame function identities |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | a floating operator outside the fast form |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | a saturating operator outside the narrow fast form |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | a shift without a fixed native width |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | a terminator outside the fast form |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | a value outside the fast form |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | an instruction outside the fast form |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | an operator outside the fast form |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | emitter | 1 | an unknown fast callee |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/TextView.hs | emitter | 1 | a text-view operation without its exact operand and result carriers |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a capture without a native representation |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a closure over an unknown function |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 2 | a conversion from a value that is not an integer |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a conversion to an unrepresented integer kind |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a hash of a value without text, bytes or an integer carrier |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a kept constant without a cell layout |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a keyed default lookup without matching key and result carriers |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a payload member without a native representation |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a rendered value without a native representation |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a text method without a native helper |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a tuple member without a native representation |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a word-map operation without matching UInt64 map carriers |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | a word-map query without its exact operand and result carriers |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an array join without matching receiver and separator carriers |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an eager logical And in frame IR |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an eager logical Or in frame IR |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an integer frame operation without an integer result |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an invalid scalar frame slot |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an operator aggregate frames do not carry |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an operator decimal frames do not carry |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an operator floating frames do not carry |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an operator text frames do not carry |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an unrepresented comparison operand |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | emitter | 1 | an unrepresented frame integer descriptor |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Kernel.hs | emitter | 1 | a flat-table kernel without its table |
| packages/pudu/v0.1/src/Pudu/Backend/Emit/Kernel.hs | emitter | 1 | a presence test without one box |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | lowering | 1 | an ambiguous entry function |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | lowering | 1 | an exported function  |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | lowering | 1 | missing solved native type facts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | lowering | 1 | programs without a main function |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | lowering | 1 | the function ' |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | lowering | 1 | this declaration |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | lowering | 1 | this program |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs | lowering | 2 | an array literal whose items have different types |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs | lowering | 1 | an array method without an array receiver |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs | lowering | 1 | an array projection with incompatible element layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs | lowering | 1 | an array reduction with incompatible accumulator layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs | lowering | 1 | an array without a native element type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/ArrayLoop.hs | lowering | 1 | a call to join with these arguments |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/ArrayLoop.hs | lowering | 1 | an array callback through a foreign token |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/ArrayLoop.hs | lowering | 1 | an array callback with no native layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/ArrayLoop.hs | lowering | 1 | an array reduction with incompatible accumulator layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/ArrayLoop.hs | lowering | 1 | an array reduction with incompatible callback result layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Body.hs | lowering | 1 | this construct |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Call.hs | lowering | 1 | output without a represented Result[(), Str] type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Call.hs | lowering | 1 | this call |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Concurrent.hs | lowering | 1 | a cellOpen call without its operand |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Concurrent.hs | lowering | 1 | a cellSwap call without its operands |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Concurrent.hs | lowering | 1 | a channelPush call without its operands |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Constant.hs | lowering | 1 | a constant whose initializer has another type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Constant.hs | lowering | 1 | a constant without a portable folded value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Constant.hs | lowering | 1 | a constant without matching native value data |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Constant.hs | lowering | 1 | a constant without represented solved native type facts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Control.hs | lowering | 1 | a condition without a settled payload layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Convert.hs | lowering | 1 | this charFromCode call |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Convert.hs | lowering | 1 | this convertInteger call |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Drop.hs | lowering | 1 | a generic drop method without settled type arguments |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Drop.hs | lowering | 1 | this drop method |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/For.hs | lowering | 1 | a sequence with incompatible initial state layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/For.hs | lowering | 1 | a sequence with incompatible next state layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a callback group registration without its handler record |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a callback group without a represented handler record |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a callback operation without a represented result |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a callback registration without its handler |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a delegate construction without its group token |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a foreign call crossing output slots |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a foreign call with unrepresented loan operands |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a foreign callable without a represented crossing signature |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | lowering | 1 | a foreign length whose input positions do not match |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/FunctionBody.hs | lowering | 1 | a default outside its entry parameter type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/FunctionBody.hs | lowering | 1 | an async entry without a represented Result |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a conversion builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a Decimal builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a flat-table builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a host builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a kernel builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a rendering builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a stopping builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a store builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a text-view builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | a word-map builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | lowering | 1 | an output builtin without its represented callable type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Kernel.hs | lowering | 1 | a byte length without its buffer |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Kernel.hs | lowering | 3 | a host result without a native form |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Kernel.hs | lowering | 1 | a kernel builtin without its checked arguments |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Kernel.hs | lowering | 1 | an Option result without a native form |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Keyed.hs | lowering | 1 | a keyed operation without its collection |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Keyed.hs | lowering | 1 | a set literal whose members have different types |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Keyed.hs | lowering | 1 | a set membership probe with an incompatible layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Keyed.hs | lowering | 1 | a set without a native member type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Keyed.hs | lowering | 1 | an Option result of get without a native form |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Keyed.hs | lowering | 1 | set membership without its operands |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Lambda.hs | lowering | 1 | a call through a function value with incompatible argument layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Lambda.hs | lowering | 1 | a function value without a native function type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Lambda.hs | lowering | 1 | a lambda returning Result[(), Str] |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Lambda.hs | lowering | 1 | a lambda without a native function type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Lambda.hs | lowering | 1 | a stored callable without a body for these argument layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Lambda.hs | lowering | 1 | a task or lambda whose runtime result differs from its fixed signature |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Loan.hs | lowering | 1 | a loaned call with incompatible argument layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Loan.hs | lowering | 1 | a loaned call with incompatible writeback layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Loan.hs | lowering | 1 | a loaned callable without its final layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Match.hs | lowering | 1 | a match whose arms have incompatible native layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Match.hs | lowering | 1 | a pattern binding with incompatible native carriers |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Match.hs | lowering | 1 | incompatible layouts in alternative pattern bindings |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Match.hs | lowering | 1 | this pattern |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | a dynamic call lending other places than its method's &mut parameters |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | a dynamic loaned call with incompatible argument layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | a dynamic receiver final without its trait layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | a generic method without settled type arguments |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | a lent dynamic call with incompatible writeback layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | a lent dynamic call without compatible final layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | a method of a dynamic value no type implements |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | this method |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | lowering | 1 | toText of a Result[(), Str] value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/MethodValue.hs | lowering | 1 | a method value without a settled native signature |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/MethodValue.hs | lowering | 1 | a text method value without a native signature |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/MethodValue.hs | lowering | 1 | a trait method value without a settled native function type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/MethodValue.hs | lowering | 1 | text conversion on a dynamic variant without one payload |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/MethodValue.hs | lowering | 1 | text conversion without a settled dynamic layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Place.hs | lowering | 1 | a mutable binding with incompatible initializer and write layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Place.hs | lowering | 1 | an assignment whose value has a different type |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Place.hs | lowering | 1 | assigning a Result[(), Str] value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Place.hs | lowering | 1 | this assignment target |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Range.hs | lowering | 1 | a range operation without a held range |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Record.hs | lowering | 1 | a record constructor with incompatible field layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Record.hs | lowering | 1 | a record update with incompatible field layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Record.hs | lowering | 1 | this record |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Reference.hs | lowering | 1 | a shared reference without matching solved type facts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Reference.hs | lowering | 1 | borrowing a Result[(), Str] value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Scalar.hs | lowering | 1 | a dynamic operand without a settled payload layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Scalar.hs | lowering | 1 | a dynamic operator result without a payload variant |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Scalar.hs | lowering | 1 | an assignment used as a value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Scalar.hs | lowering | 1 | an operator on a Result[(), Str] value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/State.hs | lowering | 1 | (a message supplied by the caller) |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Store.hs | lowering | 1 | a hashOf call without its operand |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Store.hs | lowering | 1 | a mixHash call without its operand |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Store.hs | lowering | 1 | hashOf of a Result[(), Str] value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Sum.hs | lowering | 1 | a constructor outside its native sum |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Sum.hs | lowering | 1 | a constructor value without a settled native layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Sum.hs | lowering | 1 | a positional constructor with incompatible native parameters |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Sum.hs | lowering | 1 | a variant constructor with incompatible payload layouts |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Swiss.hs | lowering | 1 | a flat-table builtin without its operands |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Text.hs | lowering | 1 | a text-view primitive without its checked operand layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Text.hs | lowering | 1 | a text-view primitive without its text operand |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Try.hs | lowering | 1 | ? on a Result[(), Str] value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Try.hs | lowering | 1 | a propagated failure with an incompatible return layout |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/Tuple.hs | lowering | 1 | binding a Result[(), Str] value |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/WordMap.hs | lowering | 1 | a word-map call without its represented signature |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/WordMap.hs | lowering | 1 | a word-map value without its checked arguments |
| packages/pudu/v0.1/src/Pudu/Compiler/Lower/WordMap.hs | lowering | 1 | a word-map value without its receiver |
<!-- native-refusals:inventory:end -->

## Ledger comparison

Every refusal site, the family of branches it holds, the coverage area that
owns it, and what the refusal means for that area's state. A *shape
boundary* refuses a shape the native subset does not carry, so the program is
refused with a typed diagnostic instead of being miscompiled. An *internal
invariant* refuses a shape the checker or the lowering has already excluded,
so the branch should be unreachable and only keeps the emitter honest. An
*entry boundary* refuses a module that has no entry the native runtime can
run.

<!-- native-refusals:comparison:start -->
| Family | Site | Coverage ledger area | Boundary |
| --- | --- | --- | --- |
| C-callable export | packages/pudu/v0.1/src/Pudu/Backend/Emit/Export.hs | Entry result reporting | shape boundary: an exported function whose parameter or result C cannot carry is refused at the export; the module still compiles as a library |
| Frame entry identity | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame.hs | Entry result reporting | entry boundary: a module with no single entry, or an entry that takes parameters, has no frame to run |
| Frame block identity | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | Scalar functions, recursion, call depth | internal invariant: duplicate function identities, an unknown block target and an unknown generated callee are excluded before emission |
| Frame value shapes | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | Records, tuples, sums and collections; Errors, references and resources | shape boundary: a print value, a variant switch, a return type or an owned release without a native carrier |
| Direct body call shape | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs | Callables and generic code | shape boundary: a direct body that calls through the heap path or through a function value is emitted by the general frame path |
| Fast-form shape | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Fast.hs | Scalar functions, recursion, call depth; Complete numeric families | shape boundary: the fast emitter covers a subset of instructions, operators and widths, and refuses what it does not cover |
| Text-view carriers | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/TextView.hs | Text and bytes | shape boundary: a text-view operation without its exact operand and result carriers |
| Frame value representation | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | Complete numeric families; Records, tuples, sums and collections; Callables and generic code | shape boundary: a constant, payload, tuple, capture, closure, rendering or integer conversion without a native carrier |
| Operator carriers | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | Accepted operations with runtime refusals | internal invariant: the checker admits only the operators a carrier carries, so a refused operator is an emitter fault |
| Collection helpers | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | Text and bytes; Records, tuples, sums and collections | shape boundary: a join, word-map, keyed lookup, hash or text method without matching carriers |
| Builtin kernel carriers | packages/pudu/v0.1/src/Pudu/Backend/Emit/Kernel.hs | Records, tuples, sums and collections | shape boundary: a kernel without the table or box it reads |
| Module and entry admission | packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs | Entry result reporting; Modules and constants | entry boundary: missing solved type facts, an ambiguous entry, no main function and a program the lowering cannot represent |
| Array shapes | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs | Records, tuples, sums and collections | shape boundary: an array literal, receiver or projection without one native element layout |
| Traversal callbacks | packages/pudu/v0.1/src/Pudu/Compiler/Lower/ArrayLoop.hs | Records, tuples, sums and collections; Callables and generic code | shape boundary: a callback with no native layout, a foreign token used as a callback, or incompatible reduction layouts |
| Expression body shape | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Body.hs | Callables and generic code | shape boundary: an expression body the lowering does not carry |
| Call and output shapes | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Call.hs | Callables and generic code; Errors, references and resources | shape boundary: a call whose callee is not a known native function, or an output without a represented result type |
| Cell and channel operands | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Concurrent.hs | Host services and concurrency | shape boundary: a cell or channel builtin without the operands it reads |
| Constant folding | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Constant.hs | Modules and constants | shape boundary: a constant without a portable folded value or matching native data |
| Condition layout | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Control.hs | Platform Int/Bool, checked arithmetic, if/while, printing; Loop control and scalar loop results | shape boundary: a condition without a settled payload layout |
| Conversion calls | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Convert.hs | Complete numeric families | shape boundary: a conversion whose target or source has no native form |
| Drop method shapes | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Drop.hs | Errors, references and resources | shape boundary: a drop method the native lowering cannot represent, or a generic one without settled type arguments |
| Sequence state layouts | packages/pudu/v0.1/src/Pudu/Compiler/Lower/For.hs | Pattern matching and iteration | shape boundary: a sequence whose initial or next state layouts disagree |
| Foreign crossings and callbacks | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Foreign.hs | Host services and concurrency | shape boundary: a crossing, callback registration or callback group without a represented signature |
| Defaults and async entries | packages/pudu/v0.1/src/Pudu/Compiler/Lower/FunctionBody.hs | Callables and generic code; Host services and concurrency | shape boundary: a default outside its entry parameter type, or an async entry without a represented result |
| Builtin callable types | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Intrinsic.hs | Records, tuples, sums and collections; Modules and constants; Accepted operations with runtime refusals; Host services and concurrency | shape boundary: a builtin value whose checked callable type is not represented |
| Kernel operands and results | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Kernel.hs | Records, tuples, sums and collections | shape boundary: a kernel without its checked arguments, buffer or native result form |
| Keyed and set operations | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Keyed.hs | Records, tuples, sums and collections | shape boundary: a set, membership or keyed operation without one native member layout |
| Callable shapes | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Lambda.hs | Callables and generic code; Host services and concurrency | shape boundary: a lambda, function value or stored callable without a native function type |
| Mutable loan layouts | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Loan.hs | Errors, references and resources | shape boundary: a loaned callable without its final, argument or writeback layouts |
| Pattern layouts | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Match.hs | Pattern matching and iteration | shape boundary: a match arm, pattern binding or alternative binding without one native carrier |
| Method and dynamic dispatch | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Method.hs | Callables and generic code | shape boundary: a method, dynamic receiver or lent call without a settled trait layout |
| Method values | packages/pudu/v0.1/src/Pudu/Compiler/Lower/MethodValue.hs | Callables and generic code | shape boundary: a method or text method value without a settled native signature |
| Assignment targets | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Place.hs | Errors, references and resources | shape boundary: an assignment target or written value without a matching layout |
| Range receivers | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Range.hs | Records, tuples, sums and collections | shape boundary: a range operation without a held range |
| Record shapes | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Record.hs | Records, tuples, sums and collections | shape boundary: a record, constructor or update without compatible field layouts |
| Shared borrows | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Reference.hs | Errors, references and resources | shape boundary: a shared reference without matching solved type facts |
| Dynamic operands | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Scalar.hs | Accepted operations with runtime refusals; Callables and generic code | shape boundary: a dynamic operand or result without a settled payload layout |
| Refusal carrier | packages/pudu/v0.1/src/Pudu/Compiler/Lower/State.hs | All coverage areas | internal invariant: the shared carrier that records a lowering refusal and its message |
| Store and hash operands | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Store.hs | Records, tuples, sums and collections | shape boundary: a hash or store builtin without the operand it reads |
| Sum constructors | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Sum.hs | Records, tuples, sums and collections | shape boundary: a constructor without a settled native layout |
| Flat-table operands | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Swiss.hs | Records, tuples, sums and collections | shape boundary: a flat-table builtin without its operands |
| Text-view primitives | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Text.hs | Text and bytes | shape boundary: a text-view primitive without its checked operand layout |
| Propagation | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Try.hs | Errors, references and resources | shape boundary: a propagated failure without a compatible return layout |
| Tuple bindings | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Tuple.hs | Records, tuples, sums and collections; Errors, references and resources | shape boundary: a tuple binding or printed result without a native carrier |
| Word-map calls | packages/pudu/v0.1/src/Pudu/Compiler/Lower/WordMap.hs | Records, tuples, sums and collections | shape boundary: a word-map call or value without its represented signature |
<!-- native-refusals:comparison:end -->

## Findings by coverage area

| Coverage area | Refusal families | Finding |
| --- | --- | --- |
| Platform Int/Bool, checked arithmetic, if/while, printing | 1 | The only branch is a condition without a settled payload layout, a shape the checker excludes. The area's ordinary surface carries no refusal. |
| Scalar functions, recursion, call depth | 3 | The branches are emitter invariants and the fast form's own limits. Calls, depth checks and recursion carry no refusal. |
| Loop control and scalar loop results | 1 | The branch is the condition layout above; loop labels, breaks and continues carry no refusal. |
| Unit values, parameters and operations | 0 | No branch in the audited surface refuses a unit value, a parameter or a unit operation. |
| Entry result reporting | 3 | The branches refuse a module with no runnable entry or an export C cannot receive. A checked program with a normal entry carries no refusal. |
| Complete numeric families | 4 | The branches refuse an unrepresented integer conversion, width or operator shape. The numeric carriers themselves carry no refusal. |
| Text and bytes | 4 | The branches refuse a text-view or helper without its exact carriers. Text and byte methods carry no refusal. |
| Records, tuples, sums and collections | 21 | Every branch is a shape boundary: an aggregate, member or collection operation whose carriers do not agree. No branch refuses an ordinary aggregate program. |
| Pattern matching and iteration | 2 | The branches refuse an arm, binding or sequence whose layouts disagree. The pattern forms the ledger names carry no refusal. |
| Modules and constants | 3 | The branches refuse missing solved type facts and a constant that cannot fold. A module with solved facts and foldable constants carries no refusal. |
| Callables and generic code | 15 | The branches refuse a callable, method or value without a settled native type. Calls through a value, lambdas and generic copies carry no refusal. |
| Accepted operations with runtime refusals | 3 | The branches are internal invariants: the checker admits only the operators a carrier carries, so the area's runtime refusals still happen at run time. |
| Errors, references and resources | 11 | The branches refuse a loan, assignment, borrow, drop or propagation without a matching layout. The ledger's error and resource behavior carries no refusal. |
| Host services and concurrency | 7 | The branches refuse a foreign crossing, callback registration, builtin or async entry without a represented signature. The admitted host surface carries no refusal. |

## Grill Log

- **Q:** What counts as a refusal branch? **A:** A branch that raises a typed
  refusal for a program: the emitter's `FrameFault` and the lowering's
  `halt`, `refuse` and `nativeRefusal`. A runtime invariant abort and a
  toolchain failure are not refusals of a checked program and are not
  audited. _Rejected:_ auditing every failure path in the runtime, which
  measures the runtime's own consistency rather than the coverage claim.
- **Q:** How does the comparison stay true? **A:** The inventory is generated
  from the sources and the check fails when the page and the sources
  disagree; the comparison table is checked for the same agreement, and each
  named area must exist in the coverage ledger. _Rejected:_ a hand-kept
  branch list, which drifts the first time a branch is added.
- **Q:** Does a refusal in an implemented area mean the area is partial? **A:**
  No, when the refusal is a shape boundary or an internal invariant: it
  refuses a shape the area does not claim. A refusal of the area's ordinary
  surface would mean the ledger row overstates its state, and the audit says
  so. _Rejected:_ treating every refusal as a coverage gap, which would make
  the ledger's honest boundaries look like missing work.
- **Q:** What granularity does the comparison use? **A:** One row per refusal
  site and family, not one row per branch: a site holds branches of one
  family, and the inventory carries the branch count and each message.
  _Rejected:_ a row per branch, which would restate the inventory and hide
  the comparison under it.
- **Q:** Which areas keep a refusal on their ordinary surface? **A:** None at
  the time of the audit. Every area's ordinary surface is admitted, and the
  branches that remain are shapes the area does not claim.

## Dependencies and consumers

[[Native Emission Coverage]] · [[NATIVE-OWNERSHIP]] · [[Backend]] · [[Native
Refusal Scanner]]

## Referenced by

[[architecture/_MOC]] · [[Native Emission Coverage]] · [[handoffs/_MOC]]
