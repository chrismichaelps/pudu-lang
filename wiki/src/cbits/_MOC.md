---
type: moc
tags: [moc, module, foreign, ffi]
---

# Native Boundary Module Map

- [[Pudu FFI Bridge]] — the C/libffi adapter that turns a checked crossing description into one
  native call.
- [[Foreign Platform Loader]] — shared platform loading and reference release.
- [[Pudu FFI Callback Bridge]] · [[Pudu Private FFI ABI]] — libffi callbacks and shared ABI carriers.
- [[Pudu FFI Objective-C Bridge]] — Objective-C block invocation, runtime delegate classes, and their release (Apple only).
- [[Pudu FFI Callback Adapter]] — shared adapter struct, block literal layout, and callback lock and dispatch declarations.
- [[Pudu FFI C++ Fixture]] — the test-only C++ resource surface exported through a stable C ABI.

- [[pudu_ios_nodes.h]] — instruction codes, control kinds and the host's node table, shared by the capability headers.
- [[pudu_ios_navigation.h]] — UIKit navigation host: page stack, page sheet, and user pop and dismissal reports.
- [[pudu_ios_refresh.h]] — UIKit refresh control: user pulls reported, the indicator driven by the program's state, and unanswered pulls ended at the next wait.
- [[pudu_ios_fetch.h]] — platform URL session for the program's keyed requests: answers, cancellation, one wake timer and memory warnings.
- [[pudu-android-routes]] — Android host routes: page stack, pull to refresh, requests, cancellation and wake, checked whole before the screen changes (#971).
- [[pudu-ios-kinds]] — kind table of the iOS host, moved out of the host main file, with one entry per control kind (#934).
- [[pudu-ios-image]] — UIKit images: asset and URL sources decoded to the view size, bounded cache, IMAGED report and self-test (#973).
- [[pudu-ios-system]] — UIKit open, share sheet, clipboard and status bar, with their reports and self-test (#974).
- [[pudu-ios-storage]] — user defaults and keychain storage, with the STORED report (#980).
- [[pudu-ios-device]] — device facts, network reachability and keep-awake on the iOS host, with the DESCRIBED and NETWORKED reports (#983).
- [[pudu-ios-location]] — device location on the iOS host, with the LOCATED report and the self-test (#986).
- [[pudu-ios-notify]] — UNUserNotificationCenter notifications and LocalAuthentication confirmation, with the NOTIFIED report (#989).
- [[pudu-ios-media]] — in-app browser, speech and photo picking, with the services self-test (#989).
- [[pudu-ios-web]] — web pages, video, audio, keyboard dismissal and back, with the web self-test (#990).
- [[pudu-ios-pick]] — iOS pickers, recording, badge, toast and the secure screen setting (#991).
- [[pudu-ios-compose]] — iOS share sheet, review request, calendar editor, mail and message composers (#994).
- [[pudu-android-kinds]] — Android kind and instruction table; FOLLOW 149 and the bound 150 (#1094).
- [[pudu-android-nodes]] — Android node table and stream reader: each node's view, kind, color role and list window, and painting with the roles (#1205).
- [[pudu-android-host]] — Android host translation unit; the dispatch table, FOLLOW row included (#1094).
- [[pudu-android-services]] — Android handlers for the eleven service requests, forwarding through PuduBridge (#989).
- [[pudu-android-capabilities]] — Android capability handlers: materials, gestures, alerts, values, haptics, accessibility, menus, motion, bounds, options, moments and the keychain, each handed to Java as typed values.
- [[pudu-ios-tabs]] — UIKit tab bar: a stack per tab, bar items, tab picks, the sheet and self-test (#977).
- [[pudu-ios-values]] — UIKit value controls, their BOUNDS, OPTIONS, COUNT and MOMENT handlers, and their self-test (#934).
- [[Pudu SQLite Bridge]] — on-demand SQLite loading, statement ownership, and exact byte transport.
- [[Pudu Desktop Header]] — framework-neutral private ABI for desktop target plumbing.
- [[Pudu Desktop Adapter]] — macOS window, bitmap presentation, event pumping, and release.
- [[Pudu Desktop Host]] — the window host and frame view shared by the adapter's translation units.
- [[Pudu Desktop Menu]] — the application's menu bar from presented records, and the records it holds.
- [[Pudu Desktop Window]] — window-state records and configured density, limits and full screen.
- [[Pudu Desktop Access]] — a window's accessibility elements from a presented snapshot, and AppKit's report of them.
- [[Pudu Webview Header]] — the six-entry WebView record channel and its statuses.
- [[Pudu Webview Records]] — length-prefixed record framing and bounded URL patterns.
- [[Pudu Webview macOS Host]] · [[Pudu Webview macOS Adapter]] · [[Pudu Webview macOS View]] — WebKit windows, views, scheme requests and policy.
- [[Pudu Webview macOS Native]] — menu bar, dialogs and native surfaces in a WebView window.
- [[Pudu Webview GTK Adapter]] · [[Pudu Webview GTK Native]] — the same contract and components on WebKitGTK.
- [[Pudu Webview Windows Host]] · [[Pudu Webview Windows Adapter]] · [[Pudu Webview Windows View]] · [[Pudu Webview Windows Native]] — the same contract and components on WebView2, with lifetime-scoped callback admission.
- [[Pudu Audio Header]] — framework-neutral bounded device-playback ABI and stable statuses.
- [[Pudu Audio Adapter]] — macOS Audio Queue ownership, preallocation, refill, deadline, and release.
- [[Pudu Audio Stream Header]] — framework-neutral persistent-output ABI, snapshot layout, and stable statuses.
- [[Pudu Audio Stream Adapter]] — macOS persistent Audio Queue sessions, bounded writes, controls,
  hardware timeline, telemetry, and release.

- [[Desktop Presentation Test]] · [[Desktop Presentation Gate]] — native presentation orientation regression.

- [[Pudu Webview macOS Window]] · [[Pudu Webview macOS OS]] — window controls, state, vibrancy, tray, shortcuts, notifications, clipboard, power, displays and permitted drag regions.
- [[Pudu Webview macOS Inspector]] — a view's page inspector: open, close, toggle and state, and the reports of a person opening or closing it (#1342).
- [[Pudu Webview Windows Inspector]] — a view's page inspector: the browser process window found by title and matched to its view, opened, closed and reported (#1342).
- [[Pudu Webview GTK Host]] · [[Pudu Webview GTK Context]] · [[Pudu Webview GTK View]] · [[Pudu Webview GTK Window]] · [[Pudu Webview GTK Interaction]] · [[Pudu Webview GTK OS]] — native state, controls, OS integration and authenticated interaction.
- [[Pudu Webview Windows Window]] — retained native geometry and size constraints.
- [[Pudu Webview Windows Control]] · [[Pudu Webview Windows OS]] — window chrome, state, fullscreen, vibrancy, tray, shortcuts, notifications, clipboard, power, displays and state events.
- [[Pudu Webview Windows Cookieless]] — block-cookies requests sent through WinHTTP without cookies, with their Set-Cookie answers dropped and settled on the UI thread.
- [[Pudu Webview Windows Profile]] — verified named-store folders and private per-view profiles; [[Webview Storage Harness]] checks actual persistence.
- [[Pudu Webview Windows Environment]] · [[Pudu Webview Windows Request]] — environment creation,
  scheme/profile configuration and request/navigation policy.
- [[Pudu Webview Policy JSON Header]] · [[Pudu Webview Policy JSON]] · [[Pudu Webview Windows Policy]] — structural JSON and complete compiled rule admission.
- [[Pudu Webview Windows SDK]] — scoped compiler-aware COM interface UUID metadata.

- [[iOS Host Adapter]] — iOS host embedded into application builds, never compiled into the compiler (#916).
- [[iOS Host Layout]] — vertical viewport, safe area, keyboard layout and focus reveal.
- [[iOS Host Theme]] — semantic color roles, appearance override, and Dynamic Type text styles.
- [[iOS Host Events]] — private event queue with the text and detail word each event carries.
- [[iOS Host Controls]] — platform control factories, setters, target actions and self-test actions.
- [[iOS Host List]] — recycling list and grid cells, the row store, and scroll reports.
- [[iOS Host Material]] — surface materials realized as glass on iOS 26 or later, blur otherwise.
- [[iOS Host Gesture]] — UIKit recognizers attached to a control and their gesture events (#930).
- [[iOS Host Feedback]] — alerts presented one at a time, haptics, progress and activity indicators (#930).
- [[iOS Host Access]] — accessibility traits, hints, values and context menus (#930).
- [[iOS Host Scene]] — root controller, scene size and size classes, and lifecycle events (#930).
- [[pudu-ios-window-scene]] — the single window scene, its scene delegate, links, universal links, quick actions and kept state restoration (#1195).
- [[pudu-live]] — the command's end of the live mobile run: loopback listener, token check, commit send and event read (#1202).
- [[pudu-live-screen]] — the live screen application source, its reader thread, RESET on the first commit and its address (#1202).
- [[iOS Host Motion]] — animated groups and one spring per commit, honoring Reduce Motion (#930).
- [[iOS Host Stream]] — view stream reader: words, text fields and stream defects (#930).
- [[iOS Host Capability Test]] — self-test of the capability headers under the capability environment variable (#930).
- [[pudu-ios-permission]] — iOS permission state mapping, requests, settings and foreground re-checks (#976).
- [[pudu-ios-permission-location]] — Location and Location Always permission kinds: the location manager, settle rules and request loops, split from the permission header.
- [[pudu-collect]] — sets the run-time system's parallel collection flags, so collections run on several cores once a program starts a thread (#1293).

## Referenced by

[[src/_MOC]] · [[Foreign Call]] · [[ADR-0018 Calling a Library Written Elsewhere]]

- [[Pudu Sys Constants]] — the constant tables of the system bridge as inline functions; settled by the target's headers in native builds (#1190).

## Tagged VM (cbits/vm)

- [[pudu-vm-isa]] — opcodes 51 to 75, fault codes 13 to 15, range codes, and checked 64-bit arithmetic (#1212).
- [[pudu-vm-value]] — the 16-byte tagged value and its kind factory, including the Option and map kinds (#1212).
- [[pudu-vm-map]] — the map table: packed and indexed forms, splitmix64 probing, growth at 70 percent load (#1212).
- [[pudu-vm-arena]] — the bump arena: 8-byte aligned blocks, exact-end string bytes, and in-place extension at the top, and the text counts it forgets on reset (#1212, #1360).
- [[pudu-vm-core]] — computed-goto engines for the integer, tagged, and call bytecodes; new handlers pending (#1212).
- [[pudu-vm-jit]] — ARM64 JIT: code buffer, code cache, the untagged generator, and the tagged entry; a region the planner refuses runs in the engine (#1212, #1416).
- [[pudu_vm_a64]] — AArch64 instruction encoders for the tagged generator (#1416).
- [[pudu_vm_plan]] — per-opcode operand uses, value spans, hardware homes for scalars and floats, and the sets saved around a call (#1416).
- [[pudu_vm_jit_slots]] — register roles, exits, slot access, save and load round a call, and the item, field and push fast paths (#1416).
- [[pudu_vm_math]] — float rounding, conversions between a number and a float, and the library functions of floats as instructions (#1418).
- [[pudu_vm_jit_real]] — machine code for rounding and for the conversions and bit views of floats (#1418).
- [[pudu_vm_jit_tagged]] — machine code of each tagged instruction, the region's entry and exits, and branch patches (#1416).
- [[pudu_vm_text]] — integer and `Bool` text written into the arena, and UTF-8 character counts with an 8-entry cache (#1360).

## Mirrored source pages

### cbits

- [[Android Controls Header]]
- [[Android Events Header]]
- [[Android Platform Bridge Header]]
- [[Android JNI Header]]
- [[Android List Header]]
- [[Android Theme Header]]
- [[Android Value Controls Header]]
- [[iOS Commerce Header]]
- [[iOS Extended Header]]
- [[iOS Hardware Header]]
- [[iOS Plugin Header]]
- [[iOS Scan Header]]
- [[iOS Services Header]]
- [[iOS Surface Header]]
- [[iOS Tools Header]]
- [[iOS Wave Six Header]]
- [[Native Systems Shim]]

### cbits/sys

- [[Native Systems ABI Header]]
- [[Native Standard Library Shim Header]]
- [[Native Platform Shim Header]]
- [[Native POSIX Shim Header]]

### cbits/vm

- [[VM Arena Header]]
- [[VM Checksum Kernels]]
- [[VM Core Engines]]
- [[VM Call Frames Header]]
- [[VM HTML Escaper]]
- [[VM HTTP Header Parser]]
- [[VM Instruction Set Header]]
- [[VM ARM64 JIT]]
- [[VM x86-64 JIT Header]]
- [[VM JSON Escaper]]
- [[VM Operations Header]]
- [[VM Integer Sort]]
- [[VM String Kernels]]
- [[VM Value Header]]
- [[VM Bytecode Verifier]]
