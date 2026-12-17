---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_kinds.h"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, android, native, kinds, instructions]
aliases: [Android Host Kinds, pudu-android-kinds, pudu_android_kinds.h]
---

# pudu_android_kinds.h

## Purpose and interface

The kind and instruction code table of the Android host. It names the node kinds (`PUDU_UI_*` kinds) and the instruction codes of [[Std Mobile Stream]], with the same numbering as the iOS host in [[pudu-ios-nodes]]. It is included by the Android host translation unit [[pudu-android-host]] and by the route and service headers that dispatch on a code.

```text
PUDU_UI_FOLLOW = 149
PUDU_UI_KEEP = 150
PUDU_UI_IMMERSIVE = 151
PUDU_UI_TEXT_FLOW = 211
PUDU_UI_SCROLL_COVER = 212
PUDU_UI_INSTRUCTIONS = 213
```

Also declared in the header, without a separate entry: `pudu_no_list`, `pudu_make_image`, `pudu_make_canvas`, `pudu_make_web`, `pudu_make_video`, `pudu_make_custom`, `pudu_text_area_drive`, `pudu_search_drive`.

## Behavior

- `PUDU_UI_FOLLOW` is 149, the code of FOLLOW: a URL opened only in an installed application (#1094).
- `PUDU_UI_INSTRUCTIONS` is the bound of the instruction table. It is raised from 149 to 150 so that code 149 is inside the table.
- `PUDU_UI_KEEP` is 150, the code of KEEP: the text the program keeps for restoration (#1098). `PUDU_UI_INSTRUCTIONS` is raised from 150 to 151 so that code 150 is inside the table.
- `PUDU_UI_IMMERSIVE` is 151, the code of IMMERSIVE (#1102), which hides the system bars. `PUDU_UI_INSTRUCTIONS` is raised from 151 to 152 so that code 151 is inside the table.
- `PUDU_UI_TEXT_FLOW` is 211, the code of TEXT_FLOW (#1193). `PUDU_UI_SCROLL_COVER` is 212, the code of SCROLL_COVER (#1193). `PUDU_UI_INSTRUCTIONS` is raised to 213 so that code 212 is inside the table; codes 152 to 210 are unassigned.
- The bound is the only sentinel: a code at or above it is refused as an unknown instruction by the dispatch of [[pudu-android-host]].

## Invariants

- A code is assigned once and never reused. Each new instruction takes the next free code.
- `PUDU_UI_INSTRUCTIONS` equals one more than the highest assigned code.

## Negative Logic

- No kind or code is chosen at run time. The table is a compile-time constant.
- No Android-only meaning for a code. Android and iOS share one numbering.

## Dependencies and consumers

Included by [[pudu-android-host]], [[pudu-android-routes]] and [[pudu-android-services]]. Program side: [[Std Mobile Stream]]. Matching iOS table: [[pudu-ios-nodes]].

## Grill Log

- **Q:** Why raise the bound instead of reusing a free low code? **A:** Codes are never reused; the table bound follows the highest code. A reused code would give an old stream a new meaning on one host only.

## Referenced by

[[src/cbits/_MOC]] · [[pudu-android-host]] · [[pudu-android-routes]] · [[pudu-ios-nodes]] · [[Std Mobile Stream]] · [[NATIVE-MOBILE]]
