---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_nodes.h"
fidelity: Active
domain: "[[NATIVE-MOBILE]]"
subsystem: "[[Backend]]"
tags: [module, host, android, native, nodes, stream]
aliases: [Android Host Nodes, pudu-android-nodes, pudu_android_nodes.h]
---

# pudu_android_nodes.h

## Purpose and interface

The stream reader and the node table of the Android host. It reads words and length-prefixed text from a commit, keeps each node's view, kind, color role and list window, and paints nodes with their roles. Only the host's single translation unit includes it, so its state is private to the host.

```text
pudu_stream_defect(const char *problem, uint32_t value)   _Noreturn
pudu_word(pudu_reader *reader) -> uint32_t
pudu_text(JNIEnv *env, pudu_reader *reader) -> jstring
pudu_grow(uint32_t node)
pudu_kind_of(uint32_t kind) -> const pudu_kind *
pudu_node_id(pudu_reader *reader) -> uint32_t
pudu_node_kind(uint32_t node) -> const pudu_kind *
pudu_paint(JNIEnv *env, uint32_t node)
pudu_repaint(JNIEnv *env)
```

The table is a set of parallel arrays indexed by node id: `pudu_nodes` (the Java views), `pudu_kinds`, `pudu_paints` (the color role of each node) and `pudu_stores` (the list window rows of a list). `pudu_node_room` is their shared length. `pudu_shown_root` is the root view last shown. `pudu_self_testing` marks a self-test run. `pudu_motion_pending` and `pudu_motion_runs` record whether a commit placed into an animated group and how many commits did.

## Behavior

- `pudu_stream_defect` writes a fatal line to the log and to stderr, then aborts. Every reader failure and every bad node reference goes through it.
- `pudu_word` reads four bytes as a little-endian `uint32_t`. A read past the end of the commit is a defect.
- `pudu_text` reads a length word and then that many UTF-8 bytes as a Java string. A length past the end of the commit is a defect.
- `pudu_grow` makes the table hold a node id. The room starts at 64 and doubles until it holds the id. The four arrays grow together, and each new slot starts with no view, kind 0, no store and the default role.
- `pudu_kind_of` returns the kind's entry from the kind table. A code at or above `PUDU_UI_KINDS`, or a code with no factory, is a defect.
- `pudu_node_id` reads a node id and requires that the node has been created. A reference to a node that is not yet created is a defect.
- `pudu_paint` paints a node with its role's color, or with Ink when the node has the default role and its kind is inked. A node with the default role and an uninked kind, or a kind with no paint function, is not painted.
- `pudu_repaint` sends the Surface, Accent and Ink colors to the bridge's `surface` method as three ints, then paints every node that has a view.

## Invariants

- The four arrays always share one length, `pudu_node_room`, and an id below that length is valid in each.
- A node id is valid for reference only when its entry in `pudu_nodes` is not null.
- A new slot is never read as a created node: its view is null until the program creates the node.

## Negative Logic

- No recovery from a stream defect. The reader aborts; it does not skip the bad word.
- No paint for a node with the default role whose kind is not inked. The platform color of such a view is left as the platform set it.
- No color choice here. Roles are resolved to colors by the theme header, which this file calls through `pudu_role_color`.

## Dependencies and consumers

Depends on the JNI helpers of the host for `pudu_string`, `pudu_bridge` and `pudu_role_color`, on the list rows of the list header, on the theme header for the color roles, and on [[pudu-android-kinds]] for the kind table and `PUDU_UI_KINDS`. Included by [[pudu-android-host]]. The route handlers of [[pudu-android-routes]] read node ids and node views from this table. The program side of the stream is [[Std Mobile Stream]].

## Resolved Grill Log

- **Q:** Why does a malformed stream abort rather than skip the instruction? **A:** The stream is produced by the program's own runtime, so a bad word is a defect in the producer. Skipping it would hide the defect and leave the node table in an unknown state.
- **Q:** Why are the four arrays grown together? **A:** One node id indexes all four. A growth that left one array short would make a valid id read past its end.
- **Q:** Why does a new slot start with the default role and no view? **A:** An id the program has not created must read as absent, so the reference check in `pudu_node_id` refuses it.
- **Q:** Why does `pudu_repaint` paint every node rather than only the ones that changed? **A:** A theme or appearance change alters the colors of every role, so every shown node is affected.
- **Q:** Why does the repaint carry Ink as well? **A:** The host's own views take their text color from the same appearance as the nodes, so the bridge needs all three colors in one call.

## Referenced by

[[pudu-android-host]] · [[pudu-android-routes]] · [[pudu-android-kinds]] · [[Std Mobile Stream]] · [[NATIVE-MOBILE]]
