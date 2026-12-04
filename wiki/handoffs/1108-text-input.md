---
type: handoff
status: ACTIVE
issue: 1108
aliases: [Native Text Input]
---

# Native Text Input

Implementer owns the typed text input slice for #1108: the input value, its `Typed` wrapper and `Submitted` event, the INPUT_MODE words, and the iOS and Android host code that applies them. Independent review is not recorded on this page.

## Scope

- Typed keyboard, return key, capitalization, masking, correction and length limit for fields, search fields and text areas, in [[Std Mobile Input]].
- A `Typed` wrapper in [[Std Mobile View]] and a `typed` builder in [[Std Mobile App]].
- The `Submitted` event (kind 77) in [[Std Mobile Events]], reported by the return key on both hosts and carrying the text.
- INPUT_MODE grown by two words, correction and limit, in [[Std Mobile Stream]], read by both hosts.
- Applying a mode keeps an Android text area multi-line.

## Owned files

- `packages/pudu/v0.1/lib/Std/Mobile/Input.pudu`
- `packages/pudu/v0.1/lib/Std/Mobile/View.pudu`
- `packages/pudu/v0.1/lib/Std/Mobile/Events.pudu`
- `packages/pudu/v0.1/lib/Std/Mobile/Stream.pudu`
- `packages/pudu/v0.1/lib/Std/Mobile/App.pudu`
- `packages/pudu/v0.1/cbits/pudu_ios_controls.h`
- `packages/pudu/v0.1/cbits/pudu_ios_values.h`
- `packages/pudu/v0.1/cbits/pudu_ios_essentials.h`
- `packages/pudu/v0.1/cbits/pudu_ios_events.h`
- `packages/pudu/v0.1/cbits/pudu_android_host.c`
- `packages/pudu/v0.1/android/org/pudu/PuduEssentials.java`
- `packages/pudu/v0.1/android/org/pudu/PuduListener.java`
- `packages/pudu/v0.1/android/org/pudu/PuduBridge.java`
- `test-fixtures/stdlib/UsesMobileInput.pudu`
- `test-fixtures/stdlib/UsesMobileEssentials.pudu`

## Known limits

No selection or caret API exists yet. Next does not move focus to the following field.

## Exact next action

Run the iOS simulator suite and the Android build on the PR, then review with an independent reviewer.

## Referenced by

[[handoffs/_MOC]] · [[Std Mobile Input]] · [[Std Mobile View]] · [[Std Mobile Events]] · [[Std Mobile Stream]] · [[Std Mobile App]]
