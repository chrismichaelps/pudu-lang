---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Toolchain/HostSources.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Toolchain Host Sources]
---

# Native Toolchain Host Sources

Select the packaged host translation units and link flags from a marker in
the generated C. Write their exact contents into a temporary directory
owned by [[Backend Toolchain]], and return compiler arguments.

## Grill Log

- **Q:** How are the host translation units chosen? **A:** From a marker in the generated C. Their exact contents are written to a temporary directory for the compiler.

Embed the existing AppKit sources and headers at compiler build time and
register each file as a compiler input. Materialize them only when a macOS
program selects the desktop marker. Put the staging directory on the include path. Keep headers beside their translation
units and use one compiler invocation to preserve cancellation and atomic
publication. A program on another platform selects no AppKit source.

## Pickers and system touches (#991)

Pick sources: `cbits/pudu_ios_pick.h` for iOS and `android/org/pudu/PuduPick.java` for Android. See [[pudu-ios-pick]] and [[PuduPick]].

## System sheets (#994)

Sheet sources: `cbits/pudu_ios_compose.h` for iOS, and `android/org/pudu/PuduCompose.java` with the provider `android/org/pudu/PuduFiles.java` for Android. The provider is declared in the application manifest. See [[pudu-ios-compose]], [[PuduCompose]] and [[PuduFiles]].

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Native Desktop Adapter Delivery]]

## iOS host source (#916)

The module embeds the iOS host translation unit and its private layout header as
`iosHostSources :: [(FilePath, String)]` for [[Backend Toolchain App]]. They are data inputs
to the compiler and are compiled into the simulator app.

## Native audio (#857)

Resolved Grill Log: Select the AudioToolbox sources with an audio marker. A single staging directory serves all selected bundles.

## iOS layout source (#919)

Resolved Grill Log: embed the private layout header beside the host from the same source list. The staging step writes the original bytes for both before clang runs. See [[iOS Host Layout]].

## iOS theme source (#923)

The iOS host sources now stage the private theme header `pudu_ios_theme.h` with the host translation unit and the layout header. All three are written unchanged before clang runs. See [[iOS Host Theme]].

## iOS event and list sources (#925)

The iOS host sources also stage `pudu_ios_events.h`, `pudu_ios_controls.h` and `pudu_ios_list.h` with the host translation unit and the other private headers. All six are written unchanged before clang runs. See [[iOS Host Events]], [[iOS Host Controls]] and [[iOS Host List]].

## iOS material source (#928)

The iOS host sources also stage `pudu_ios_material.h` with the host translation unit and the other private headers. All seven are written unchanged before clang runs. See [[iOS Host Material]].

## Resolved Grill Log for the portable loader

Embed the loader header in generated C11 and stage the same header beside bundled SQLite.

## iOS capability sources (#930)

The iOS host sources also stage `pudu_ios_gesture.h`, `pudu_ios_feedback.h`, `pudu_ios_access.h`, `pudu_ios_scene.h`, `pudu_ios_motion.h`, `pudu_ios_navigation.h` ([[pudu_ios_navigation.h]]), `pudu_ios_refresh.h` ([[pudu_ios_refresh.h]]) and `pudu_ios_capability_test.h` with the host translation unit and the other private headers. All of them are written unchanged before clang runs. See [[iOS Host Gesture]], [[iOS Host Feedback]], [[iOS Host Access]], [[iOS Host Scene]], [[iOS Host Motion]], [[iOS Host Refresh]] and [[iOS Host Capability Test]].

## iOS network source

The iOS host sources also stage `pudu_ios_fetch.h` ([[pudu_ios_fetch.h]]) immediately after `pudu_ios_refresh.h` and before `pudu_ios_capability_test.h`. It holds the FETCH, CANCEL and WAKE handlers and the URL session. The list therefore has eighteen entries in all: the host translation unit and seventeen private headers, each written unchanged before clang runs. See [[iOS Host Fetch]].

## iOS node table source

The iOS host sources also stage `pudu_ios_nodes.h` ([[pudu_ios_nodes.h]]) between `pudu_ios_motion.h` and `pudu_ios_navigation.h`, with the host translation unit and the other private headers. It holds the instruction codes, the control kinds and the node table that the capability headers read, so it is staged before any header that includes it. The list therefore has seventeen entries in all: the host translation unit and sixteen private headers, each written unchanged before clang runs.

The reader header [[iOS Host Stream]], pudu_ios_stream.h, is staged with the same private headers.

## Web view source (#1306)

The web view marker selects the packaged macOS web view adapter sources. The program links WebKit, LocalAuthentication and Security with it. The interpreter links the same adapter, so both engines share one implementation. See [[Native Host Webview]].

## Device sources (#983)

The iOS host sources stage `pudu_ios_device.h` ([[pudu-ios-device]]) with the other private headers, and the host translation unit includes it once. The Android sources stage `PuduDevice.java` ([[PuduDevice]]) with the other platform classes.

## Location sources (#986)

The iOS host sources stage `pudu_ios_location.h` ([[pudu-ios-location]]) with the other private headers, and the host translation unit includes it after the permission header. The Android sources stage `PuduLocation.java` ([[PuduLocation]]) with the other platform classes.

## Location permission source

The iOS host sources also stage `pudu_ios_permission_location.h` ([[pudu-ios-permission-location]]). It is included by `pudu_ios_permission.h`, so it is staged with the other private headers and written unchanged before clang runs. See [[pudu-ios-permission]].

## Services sources (#989)

The iOS source list adds `pudu_ios_notify.h` and `pudu_ios_media.h`. The Android list adds `pudu_android_services.h` and the Java sources `PuduNotify.java`, `PuduAlarm.java`, `PuduAuth.java` and `PuduMedia.java`.

## Window scene source (#1195)

The iOS source list adds `pudu_ios_window_scene.h` after `pudu_ios_host.m` and the other private headers, so it is staged with them and written unchanged before clang runs. The host translation unit includes it after the application delegate's dependencies. See [[pudu-ios-window-scene]].

## Desktop platform sources (#1190)

Host sources and link flags are selected from the target platform record of
[[Backend Desktop Target]], not from the machine running the compiler. A desktop
executable for another system therefore never receives the sources of its host, and the
staging directory is created only for a marker the target's platform accepts.

## Relative paths (#1192)

`stageSources` writes each packaged file at its relative path under the staging
directory, so a translation unit includes its headers by the same relative names the
packaged list gives them. Each file's bytes are written unchanged. The shim objects of
[[Backend Toolchain Shims]] are staged this way before their compile.

## Refusal and deferred request sources (#1301)

The Android sources add these Java classes to the platform list: `PuduRefusal.java`, which sends the unavailable event; `PuduLater.java`, which keeps events that arrive with no activity; `PuduFence.java`, the geofence receiver; `PuduJob.java`, the job service; and `PuduCapture.java`, the screenshot observation. The receiver and the job service are declared in the application manifest. See [[PuduRefusal]], [[PuduLater]], [[PuduFence]], [[PuduJob]] and [[PuduCapture]].
