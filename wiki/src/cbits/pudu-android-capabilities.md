---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_capabilities.h"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, android, native, capabilities, accessibility, jni]
aliases: [pudu-android-capabilities]
---

# pudu-android-capabilities

## Purpose and interface

Private capability handlers of the Android host, included once by the host
translation unit `pudu_android_host.c`. Each handler reads one instruction from the
stream, checks it against the node it names, and calls a static bridge method on
`PuduBridge` through JNI. The instructions are the ones beyond building the tree:
materials, gestures, alerts, value controls, haptics, accessibility, menus, motion,
bounds, options, page counts, moments, the keychain, the power query and the media
pick. Where the iOS host refuses an instruction, these handlers refuse it with the
same wording.

## Handlers

| Handler | Instruction in the stream | What it does |
| --- | --- | --- |
| `pudu_do_material` | material | Checks the node is a material node and the code is known, then calls `materialStyle` with the surface color role. |
| `pudu_do_gestures` | gestures | Calls `gestures` with the node, the tag and the recognizer mask, which must be below 32. |
| `pudu_do_alert` | alert | Reads the tag, the style (0 or 1), title, message and up to three choices, then calls `alert`. In a self-test it prints `PUDU_ALERT` with the title. |
| `pudu_do_value` | value | Sets a number on a value node. A choosing control (wheel or segmented) refuses an index past its last row or segment. |
| `pudu_do_haptic` | haptic | Plays a haptic with code 1 to 7, and in a self-test prints `PUDU_HAPTIC`. |
| `pudu_do_traits` | traits | Passes the node and its accessibility mask to `traits`; a mask of 2^19 or more is refused. |
| `pudu_do_access_hint` | access hint | Passes the hint text to `accessHint`. |
| `pudu_do_access_value` | access value | Passes the value text to `accessValue`. |
| `pudu_do_menu` | menu | Reads the tag and up to three choices, then calls `menu` on the node. |
| `pudu_do_actions` | actions | Reads the tag, a count and each action name, then calls `actions`. |
| `pudu_do_animate` | animate | Turns the layout animation of a container's children on or off. A node that holds no children is refused. |
| `pudu_do_bounds` | bounds | Sets low, high and step on a bounded node. An inverted range or a step below one is refused. |
| `pudu_do_options` | options | Reads a count of labels and gives them to a node that takes options. Zero options is refused. |
| `pudu_do_count` | count | Sets the total page count on a page control. |
| `pudu_do_moment` | moment | Sets a date picker's moment: a mode below `PUDU_MOMENTS` and the seconds as two words, high then low. |
| `pudu_do_keychain` | keychain | Passes the tag, the operation, and the service, account and secret text to `keychain`. |
| `pudu_do_power_query` | power query | Asks `powerQuery` for the battery state, tagged for the reply. |
| `pudu_do_media_pick` | media pick | Passes the tag and the pick kind to `mediaPick`. |

## Algorithm and invariants

- The node id is read first and the handlers that act on a view check its kind before
  they touch it. A mismatch is a stream defect, not a silent no-op.
- Choice lists arrive as a count, then a role and a label per choice. The helper
  `pudu_choices` builds an int array of roles and a string array of labels, and
  refuses a role at or above the number the caller accepts.
- Text is converted through `pudu_text`. The choice and option labels release their
  local references after they are stored in the array.
- The moment seconds are rebuilt from two 32-bit words, so a date past the range of
  one word is carried without loss.

## Negative Logic

- The C side never creates or updates a view. It reads the stream, validates the
  values, and hands typed arrays and scalars to Java.
- No handler keeps state between instructions. Any state (the accessibility mask, the
  choice labels, the action names) is held by the Java view it was given to.

## Dependencies and consumers

[[pudu-android-routes]] and [[pudu-android-services]] (the other private handler
sets of the same host), [[PuduAccess]] (the accessibility delegate the traits,
hint, value and actions reach), [[Native Android Activity]] (the activity whose
views these handlers reach through the bridge), [[Std Mobile Stream]] (the
instruction numbering both hosts share).

## Grill Log

- **Q:** Why does the C side read the stream and hand typed arrays to Java instead of
  building the views itself?
  **A:** The views, their theme and their accessibility belong to the Android view
  system, which is only reachable from Java. C reads each instruction once, checks it
  against the node kind, and passes the result across JNI as a plain value or array.
  Java owns every view and decides how it looks. _Rejected:_ building views through
  JNI calls from C.
- **Q:** Why does every handler refuse an unknown code instead of ignoring it?
  **A:** A stream that carries an unknown material or haptic code comes from a program
  built against a different runtime. Ignoring the code would hide that mismatch, so
  the handler reports it as a stream defect, the same as the iOS host does.

## Referenced by

[[src/cbits/_MOC]] · [[Android Host]]
