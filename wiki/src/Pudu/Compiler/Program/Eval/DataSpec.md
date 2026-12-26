---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/DataSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, data, evaluation, mobile]
aliases: [Pudu Compiler Program Eval Data Spec]
---

# Pudu Compiler Program Eval Data Spec

## Purpose and interface

Evaluation spec for collections, memory layout, flat maps, columnar vectors and the stdlib mobile fixtures. `testDataEvaluation` runs each fixture through the program runner and asserts the value it answers. The mobile entries cover the view stream, the list, the theme, the material, the capabilities, the navigation stack, and the refresh stream and insets.

The mobile entries checked by this spec:
- `test-fixtures/stdlib/UsesMobileView.pudu`: asserted to answer `30` ([[Uses Mobile View]]).
- `test-fixtures/stdlib/UsesMobileNavigation.pudu`: asserted to answer `20`, the number of checks in the file ([[Uses Mobile Navigation]]).
- `test-fixtures/stdlib/UsesMobileTabs.pudu`: asserted to answer `11`, the number of checks in the file ([[Uses Mobile Tabs]]).
- `test-fixtures/stdlib/UsesMobileRefresh.pudu`: asserted to answer `9`, the number of checks in the file ([[Uses Mobile Refresh]]).
- `test-fixtures/stdlib/UsesMobileResource.pudu`: asserted to answer `12`, the number of checks in the file ([[Uses Mobile Resource]]).
- `test-fixtures/stdlib/UsesMobileMemo.pudu`: asserted to answer `5`, the number of checks in the file ([[Uses Mobile Memo]]).
- `test-fixtures/stdlib/UsesMobileDevice.pudu`: asserted to answer `10`, the number of checks in the file ([[Uses Mobile Device]]).
- `test-fixtures/stdlib/UsesMobileLocation.pudu`: asserted to answer `9`, the number of checks in the file ([[Uses Mobile Location]]).
- `test-fixtures/stdlib/UsesMobileSystem.pudu`: asserted to answer `16`, the number of checks in the file, two of them for FOLLOW (#1094), two for state restoration (#1098) and one for immersive mode (#1102) ([[Uses Mobile System]]).
- `test-fixtures/stdlib/UsesMobileNativeFull.pudu`: asserted to answer `101`, the number of checks
  in the file. It covers every native mobile request and event, refusals included, and event `111`.
- `test-fixtures/stdlib/MemoRenderLambda.pudu`: asserted to be refused with exactly `["W3006","W3006","E3103"]`, a memo render written as a lambda ([[Memo Render Lambda]]).
- `test-fixtures/stdlib/MemoRenderLocal.pudu`: asserted to be refused with exactly `["W3006","W3006","W3006","E3103"]`, a memo render held by a local binding and passed through an import alias ([[Memo Render Local]]). The fixtures do not accept the `mobile` feature, so the W3006 warnings are part of the asserted output.
- `test-fixtures/stdlib/UsesMobileTheme.pudu`, `UsesMobileList.pudu`, `UsesMobileMaterial.pudu` and `UsesMobileCapabilities.pudu`, run by the same function; their expected values are in the file.

Other fixtures in the function cover lists, structures, ordered and relational maps, buffers, flat maps, columns, hash maps, database rows and the all-collection fixtures. They are listed in the file and are not described here.

## Invariants

- Each entry's result is compared with an exact expected value. A count is never a success by itself.
- The spec runs through the shared program runner, so it reads the same fixtures the interpreter reads.

## Negative Logic

- No simulator is needed. The mobile fixtures use only the pure interface of their modules.
- No foreign call is made by any mobile fixture checked here.

## Dependencies and consumers

Depends on the shared runner in `Pudu.Compiler.Program.Common` and on the fixtures above. The mobile fixtures' pages are [[Uses Mobile View]], [[Uses Mobile Navigation]] and [[Uses Mobile Refresh]].

## Resolved Grill Log

- **Q:** Why one spec for every mobile fixture? **A:** The fixtures share the same runner and the same exact-count contract, so one place states the expected count of each.
- **Q:** Should the refusal tests filter lifecycle warnings? **A:** No; the fixtures do not accept the feature, so W3006 is the correct observable output and is asserted exactly.
## Services (#989)

The fixture [[Uses Mobile Services]] (`test-fixtures/stdlib/UsesMobileServices.pudu`) expects 18 checks: the words of each of the eleven requests, the decoding of each of the seven events, and the refusal of a malformed POWERED and a malformed SENSED.

## Pickers and system touches (#991)

`UsesMobilePick` ([[Uses Mobile Pick]]) expects 8 checks.

## System sheets (#994)

`UsesMobileCompose` ([[Uses Mobile Compose]]) expects 7 checks.

## Grill Log

- **Q:** Is it enough that each collection module runs?
  **A:** No. Every export is checked against a stated answer, because a result with the right shape but wrong contents would otherwise pass.
- **Q:** How is the recency-ordered map checked?
  **A:** As a sequence, not a set. The sample is built out of alphabetical order so a sorting map cannot pass, and a write to an existing key leaves it in place; only `touch` moves it.

- **Q:** Why did the HashMap, Map, SortedMap and LinkedMap counts change?
  **A:** Their fixtures gained checks for the entry operations; the expected counts are 53, 66, 53 and 49.

## Tuple parts and array items (#1408, #1409)

Runs the item-reading fixture, which must answer `0` broken laws, and so checks the array item and tuple part laws through the program path (#1408).

## Referenced by

[[Uses Mobile Memo]] · [[Uses Mobile Navigation]] · [[Uses Mobile Refresh]] · [[Uses Mobile View]] · [[Eval Data Tests]]
