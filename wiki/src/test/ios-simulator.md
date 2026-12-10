---
type: module
path: "@root/test/ios-simulator.mjs"
fidelity: Active
tags: [module, test, native, mobile]
aliases: [iOS Simulator Run]
---

# iOS Simulator Run

## Purpose and interface

`node test/ios-simulator.mjs <pudu>` builds a Pudu program for
`ios-simulator-arm64`, links it into a minimal application and compares what
the application prints on a booted simulator with `pudu run`.

Use `--require-simulator` to make an unavailable simulator a failure, and optional `--shard=N/3` (`1/3`, `2/3`, or `3/3`) to run one shard of the suite in parallel CI. Each shard overlaps private simulator creation and cold boot (`simctl bootstatus -b`) with parallel `.app` and `refusedApp` prebuilding (`runPool`). [[iOS Simulator CI]] uses both flags.

## Algorithm and invariants

- Reports unavailable prerequisites outside Apple silicon macOS, when
  `xcrun` is missing, or when no iOS simulator runtime is installed. The
  default mode skips and required mode fails.
- The program calls `abs` and `strlen` through `foreign "c"` and calls
  `CFAbsoluteTimeGetCurrent` through the CoreFoundation system framework.
  It checks that the returned timestamp is positive, so the host and simulator
  can compare stable output.
- Compile a small C framework for the simulator with an `@rpath` install name,
  sign it inside the app's Frameworks directory, and resolve its symbol from
  Pudu without linking the host directly to the framework. Run the same C
  implementation through a macOS dylib to compare interpreter output.
- `main.m` owns `main`, calls `pudu_program_run` inside an autorelease pool,
  prints the status it returns and ends, so the launch finishes by itself.
- Each example is built before the run's first launch by `prebuild` in [[iOS App Builds]],
  through `pudu build --native --target ios-simulator-arm64 --app`
  ([[Backend Toolchain App]]), which compiles and links the application, writes its
  `Info.plist` and signs it. The script does not compile inline.
- `mobileApp` waits for its prebuilt app for up to 30 minutes (`buildWait`). A failed build
  throws its log at that step.
- `exampleEntries` finds each example named in a `mobileApp` call, as `examples/mobile/<Name>.pudu`
  or in a folder of its own under `examples/mobile/`, and passes it to `prebuild`. It also reads the family table's names.
- `PUDU_IOS_SHARD="i/n"` runs only the parts whose name hashes to shard `i` of `n`. The parts are
  the example names, `foreign`, `refusals` and `matrix`; the three CI shards together cover
  every part. `wanted(part)` combines the shard with `PUDU_IOS_ONLY`, and a part outside both is
  printed as `SKIP iOS <part>`.
- Shard 2 runs the Toolbox example last, after Showcase. The Toolbox run leaves a notification
  prompt on the device that outlives the app, even after uninstall, and the simulator cannot pre-grant
  notifications. Every application launched after it on the same device stays inactive, so Where's
  location request is never asked and Showcase never reports. Shard 3 starts its own devices and is unaffected.
- The script creates its own iPhone device, boots it, installs, launches with
  `--console-pty` capturing standard output, and deletes the device afterwards
  on every path. An explicit `PUDU_IOS_SIMULATOR_UDID` instead uses an already
  booted test simulator and uninstalls the apps it installed after each case.
  Private devices retain test apps until device deletion, so per-app
  uninstall is skipped there.
- Passes when the captured lines equal `pudu run`'s output followed by the
  status line.
- `run` closes each step's stdin and kills a step past its timeout with SIGKILL,
  so no step waits on input and a timed-out step cannot hold the suite.
- Each launch attempt prints a `LAUNCH iOS <bundle> attempt <n>` line before it starts, so a
  slow step shows as progress in the log.
- Every `simctl launch` passes `--terminate-running-process`, so a retried launch ends whatever an
  earlier attempt left running and its console carries only the new process's output.
- An expected label may be a regular expression, for labels whose text depends
  on the machine (About's version, model, locale, zone and link); the count and
  order of labels must still match exactly.
- The layout filter includes `PUDU_DEVICE` and `PUDU_LOCATION` lines.
- Every line the suite prints goes through `say`, a synchronous write to stdout.
  Each step blocks the event loop, and stdout to a pipe is otherwise written only
  when the loop runs, so a CI log would lag behind or appear stuck.
- Each example is built once per content hash and reused by every family that launches it;
  see [[iOS App Builds]] for the cache. The matrix installs the same app on each device.

## Dependencies and consumers

[[Native Mobile Targets]], [[Backend Toolchain Library]], [[iOS App Builds]]. Run on an Apple silicon Mac with an installed iOS runtime.

## Resolved Grill Log

- **Q:** Use the two-minute tool timeout for a complete app build? **A:** The
  build includes Pudu compilation, SDK probing, C compilation, linking,
  and signing. Give that command five minutes so individual tool failures
  can reach the caller with their own diagnostics.
- **Q:** Uninstall each app on a private device? **A:** Device deletion already
  removes every app. Avoid an extra service call that can time out on a cold
  hosted runner. Explicitly reused devices still need per-app cleanup.

- **Q:** Why create a device rather than use an existing one? **A:** An
  existing device may be booted by its owner; a private device is deleted
  afterwards without touching anyone else's.
- **Q:** Why not start `UIApplicationMain`? **A:** The check is that the
  library runs inside an application process the host owns; a run loop would
  only make the launch wait. Where a host calls the entry is its framework's
  choice.

- **Q:** Why reuse builds across families? **A:** The simulator build of an example
  does not depend on the device it is installed on; rebuilding it per family only adds
  compile time on a runner already running two simulators, which pushed builds past
  their timeout. _Rejected:_ a longer build timeout, which hides the duplicate work.
- **Q:** Does the Objective-C bridge hold on iOS? **A:** `objectiveCSmoke` builds
  pools, blocks and a delegate for the simulator and requires the interpreter's
  output.
- **Q:** Why SIGKILL on timeout? **A:** A step that ignores the polite signal
  would otherwise keep the suite waiting past its own timeout; a killed step
  fails with its timeout named, which is what the log should show.
  _Rejected:_ SIGTERM alone.
- **Q:** Why does Toolbox run last in shard 2? **A:** Its notification prompt outlives the app on the
  device, so any later application on that device stays inactive and never reports. Last in the shard
  confines the effect. _Rejected:_ pre-granting notifications, which the simulator does not support; a
  separate device per app, which costs a boot per app.

## Cold simulator timing (#899)

Hosted macOS runners failed intermittently with `spawnSync xcrun ETIMEDOUT`
while installing or first launching the app on a newly booted simulator, under
the two-minute default every tool call shared. Install and launch now wait up
to five minutes, a timeout names the command that expired, and a launch that
timed out or reported no `PUDU_SMOKE` line is terminated and tried once more.
The first simulator query, listing runtimes, gets the same five-minute allowance as installing and launching, because a cold simulator service on a hosted runner can take minutes to answer it (#909). Cold `simctl create` and `xcrun clang` smoke-shim/app invocations also use `simulatorTimeout` / `appBuildTimeout` (five minutes) so cold Xcode SDK initialization never trips the two-minute default (#1073).

Resolved Grill Log:
- A device the script creates waits up to ten minutes for its first boot; a second family booting beside the phone is slower than the five-minute install and launch limit allows.
- Retry only the absence of a report; any line the app did
report is compared as is, so a wrong value can never pass on a second try.
_Rejected:_ retrying the whole smoke, which would also hide compile or
foreign-call regressions.

## Counter example (#909)

The script also builds and runs the counter example, `examples/mobile/Counter.pudu`, with the iOS host adapter ([[iOS Host Adapter]]). It runs the program with `PUDU_UI_SELFTEST=3` and expects `PUDU_LABEL Count: 3` and status 0. It also records `PUDU_FIRST_FRAME_MS` and the linked executable size in bytes.

The script also builds `examples/mobile/Form.pudu` ([[Native Form Example]]) and runs it twice with `PUDU_UI_TYPE=Ada`. With no taps, the label must read `Hello, Ada (subscribed)`. With one tap of every button (Clear), it must read `Hello, stranger`. Both runs must exit with status 0.

## Keyed list example (#914)

The script runs `examples/mobile/List.pudu` ([[Native List Example]]) with `PUDU_UI_TYPE=Milk`, then taps every button in three rounds, each round pressing Add and then Reverse. The labels must read, in screen order, `3 items`, `Milk 3`, `Milk 1`, `Milk 2`, and the run must exit with status 0.

Every app's labels are compared in screen order, so a reordered or missing row fails even when each label text is present.

## Themed example (#923)

The script runs `examples/mobile/Themed.pudu` ([[Native Themed Example]]) with `PUDU_UI_THEME_TEST` set. The run must print these lines, in order, and exit with status 0:

- `PUDU_THEME ink light #1F2A44FF dark #E8EEFFFF`: the ink label's text color resolved under the light and dark traits.
- `PUDU_THEME appearance dark`: the window's user-interface style override is dark.
- `PUDU_THEME type grows`: the Body style's font at the accessibility extra-large content size is larger than at the default size.

Resolved Grill Log: assert the resolved colors and the font size, not only that the program exits. A theme that is accepted but never painted would otherwise pass.

## List example (#925)

The script runs `examples/mobile/Catalog.pudu` ([[Native Catalog Example]]) with `PUDU_UI_LIST_TEST` set. The run must print these lines, in order, and exit with status 0:

- `PUDU_LIST reached Item 1000`: the self-test scrolled the first list to its last item, and that item's cell shows its label.
- `PUDU_LIST reused`: fewer cells were made than a fifth of the 1,000 items.
- `PUDU_CELLS <made> of <total> items`: a measurement of the cells made, printed for the record.

The label report must also list exactly the last 120 items, `Item 881` through `Item 1000`, in screen order. The window clamps at the end of the list, so the final window holds items 881 to 1000 and no others.

Resolved Grill Log: assert the reached label and the reuse count, not only the exit status. A list that never scrolls, or that builds every cell, would otherwise pass.

## Refused list instruction (#925)

The script's helper `refusedApp` runs a third case: a RANGE instruction, written directly with `Std.Mobile.Stream`, is applied to a label. The process must abort with `pudu: a view stream shaped a node that is not a list: 0`, and no first frame may be reported.

Resolved Grill Log: the refusal belongs to the host, which alone knows the node's kind; the Pudu stream is well formed, so only the simulator can reject it.

## Application output collision (#916)

Once per run, in the `refusals` part, build a minimal Pudu program into an existing `.app` directory
containing a marker. Require `E6006` and verify the marker bytes survive. The
collision exercises bundle publication regardless of the view tree or device
family. Each Counter run separately builds, installs, and boots its app.

Resolved Grill Log: assert both the observable refusal and the preserved file. An
exit code alone could hide a build that damaged the old path before failing.

## Scrolling and keyboard (#919)

The feed reports its safe scroll viewport and all 40 labels in order. The host self-test focuses
the field below the initial viewport, waits for the keyboard guide to shrink the viewport,
verifies the field is visible, then dismisses the keyboard and checks the restored viewport. A generated app first sends an empty update, which must produce no first-frame report. It then sends APPEND to a label and must terminate with the existing stream defect diagnostic.

Resolved Grill Log: observe platform layout and the field frame. A generated focus event alone
cannot show whether the viewport actually resized.

## Refused stream checks (#923)

The script's helper `refusedApp(device, scratch, what, imports, body, refusal)` writes a
program, builds it with `--app`, launches it on the device, and requires the given host
refusal. It also requires that no first frame is reported and that the process does not exit
with a clean status. Two cases run through it:

- Invalid group placement: the message is unchanged from the #919 check.
- A text style on a group: `View.Styled(Theme.Body, View.Column([]))` is mounted and applied,
  and the process must abort with `pudu: a view stream styled a node that shows no text: 0`.

Resolved Grill Log: Q: Why test the refusal on a simulator rather than in the fixture? A: The
refusal belongs to the host; the Pudu stream for it is well formed, so only the host can reject
it.

## Device run (#983)

The script runs `examples/mobile/About.pudu` ([[About Example]]) with `PUDU_UI_DEVICE_TEST` set. The run must print `PUDU_DEVICE awake yes` and show the labels `Platform: ios`, `Scale: 100` and `Online: true`, then exit with status 0. A refused run sends a NETWORK word of 2, which must end with the stream defect `set network watching to 2`.

## Location run (#986)

The script runs `examples/mobile/where/Where.pudu` ([[Where Example]]) with `PUDU_UI_LOCATION_TEST` set, after a privacy grant for location and `simctl location set 18.4655,-66.1057`. The run must print the labels `Permission: Granted`, `Latitude: 184655000` and `Longitude: -661057000`, and a `Fixes:` label with a count of at least 1; it must also print a `PUDU_LOCATION` line, then exit with status 0. A run entry may carry `location`, the coordinate pair the script sets with `simctl location set` before the application starts.

A second run with location revoked must print `Permission: Blocked`, `Latitude: none` and `Fixes: 0`. A refused application built with accuracy code 7 must end with the stream defect `used unknown location accuracy 7`.

## Glass material (#928)

The script runs `examples/mobile/Glass.pudu` ([[Native Glass Example]]) with `PUDU_UI_MATERIAL_TEST` set, on two runtimes:

- The newest installed runtime, iOS 26 or later. The run must print `PUDU_MATERIAL glass`, the label `Glass` in screen order, and exit with status 0.
- The first installed iOS runtime older than 26 (iOS 18.0 on the development Mac). The run must print `PUDU_MATERIAL blur`, the same label, and exit with status 0. The script creates a private iPhone device on that runtime and deletes it afterwards, as above. If no runtime older than 26 is installed, this run is skipped and the script says so.

Resolved Grill Log: assert the realization line on each runtime, not only the exit status. A glass branch that a pre-26 system also reached would otherwise pass the fallback run.

## Device matrix (#926)

After the iPhone runs, the script picks the newest available device type of every other family
the selected runtime supports, iPad and any new family, and runs Counter, Feed and Catalog on
each. The script fails if a family the runtime offers cannot boot a device of that family.
Each run uses a private device that is deleted afterwards, as above. A newly
created device gets ten minutes for its first boot.

Resolved Grill Log: one device per family, newest first, so a new emulator type is exercised as
soon as its runtime is installed. A family the runtime offers that fails to boot is a failure,
not a skip; a skip would hide the regression the matrix exists to catch. _Rejected:_ a fixed list
of device names, which would miss families the list does not name.

## Pseudo-terminal line endings (#1112)

`launch` splits the console output on any run of carriage returns before a newline.

Resolved Grill Log:
- **Q:** Why split on any run of carriage returns rather than one optional `\r`? **A:** Through `simctl launch --console-pty` a host line ending in `\r\n` can arrive as `\r\r\n`. Splitting on a single optional `\r` left one on every line, so label checks failed while the log, which drops carriage returns, showed matching text.
  _Rejected:_ retrying the launch, which would hide the mismatch rather than read the text the host printed.

## Launch exit status (#1155)

`launch` accepts any launch whose output carries the app's status line, even when `simctl launch` exits non-zero. An app that prints its status and returns can be gone before the simulator finishes the launch, and `simctl` then exits 3 ("the process did launch, but has since exited"). Only a launch that timed out or printed no status line is retried; a non-zero exit is reported with its code and output.

Resolved Grill Log:
- **Q:** Why not trust simctl's exit code? **A:** It reports whether the launch request completed, not whether the app ran; the status line the app prints is the proof (refs #1155).
- **Q:** What limit does the smoke test give its own compiles? **A:** `appBuildTimeout`, like every other native build in the harness. The first native build on a cold runner compiles the runtime with an empty object cache, and the 120 s default of `run` killed it intermittently. Refs #1175.
- **Q:** How are the Remote and Gallery request counts kept to one launch? **A:** `launch` runs an optional `beforeAttempt` before each try, and those runs pass the fetch server's `reset`, which signals it (SIGUSR2) and waits for its `resets` count to rise. A retried launch starts from zero, so its `/limited` answers 429 again and `/profile` is counted once. Refs #1176.

## Referenced by

- **Q:** Where do foreign-interface apps live? **A:** `test/ios-foreign-apps.mjs`; the smoke
  passes its run, launch and uninstall helpers so this script stays under 500 lines.

[[Native Mobile Targets]] · [[Native Mobile Targets Delivery]] · [[Native Controls Delivery]] · [[Native Keyed Lists Delivery]] · [[Native iOS Theming Delivery]] · [[Native iOS Recycling Delivery]] · [[iOS Foreign Apps Test]]

## Capability showcase (#930)

The Showcase, `examples/mobile/Showcase.pudu` ([[Native Showcase Example]]), is run with `PUDU_UI_CAPABILITY_TEST` set, and with `PUDU_UI_SELFTEST` also set so that the haptic line is printed. Its expected report lines are listed in [[Native Showcase Example]]. The self-test sequence is [[iOS Host Capability Test]].

Negative logic: this script does not yet compare the capability lines. The Showcase run is manual until the suite records them.

## Navigation run

The Pages example, `examples/mobile/Pages.pudu` ([[Native Pages Example]]), runs with `PUDU_UI_NAVIGATION_TEST` set and `PUDU_UI_SELFTEST` set to `0`. The script waits for the labels `Pops: 1` and `Dismissals: 1` and compares five lines, in order: `PUDU_NAV pushed`, `PUDU_NAV popped once`, `PUDU_NAV sheet shown`, `PUDU_NAV sheet dismissed once` and `PUDU_NAV sheet closed without echo`. The self-test sequence is described in [[pudu_ios_navigation.h]].

Refusal: a stream whose NAVIGATE names the route id 1 twice is refused before any controller changes. The script compares the refusal line with `pudu: a view stream showed two routes with id 1`.

Resolved Grill Log: the run asserts the labels as well as the lines, so a report that prints correctly while the screen shows a stale count still fails. _Rejected:_ comparing the lines alone, which would pass a screen that never applied the pop.

## Remote run

The Remote example, `examples/mobile/Remote.pudu` ([[Native Remote Example]]), runs with `PUDU_UI_FETCH_TEST` set and `PUDU_UI_SELFTEST` set to `0`. The script runs `withFetchServer`, which starts [[Test Fetch Server]] and reads its request counts after the app exits. `withFetchServer` takes the example it drives and is skipped with it. The app's base URL is passed through `PUDU_FETCH_BASE`.

The labels `Profile: 200 profile body` and `Limited: 200 limited body` must appear, and the layout must print `PUDU_FETCH loaded`. The run then asserts that the profile was requested once, since two descriptions and the fresh policy share one request, and that the limited path was requested twice, once refused with 429 and once after Retry-After. The pass line is `PASS iOS Remote requests: profile once, limited twice`. The host behaviour is in [[pudu_ios_fetch.h]].

## Refresh run

The Refresh example, `examples/mobile/Refresh.pudu` ([[Native Refresh Example]]), runs with `PUDU_UI_REFRESH_TEST` set. The script compares the four `PUDU_REFRESH` lines the self-test prints, in the order the steps run: `PUDU_REFRESH insets reported`, `PUDU_REFRESH answered pull refreshing`, `PUDU_REFRESH finished by the program` and `PUDU_REFRESH unanswered pull stopped`. The run must exit with status 0. The labels the run compares are `Pulls: 2` and `Insets: top true`: the top inset must be positive on the simulator. The self-test sequence is described in [[pudu_ios_refresh.h]].

Refusal: a stream whose REFRESH names a label node is refused before any controller changes. The process must abort with `pudu: refreshed a node that does not scroll: 0` for the label's node id, and no first frame may be reported.

Resolved Grill Log: the refusal belongs to the host, which alone knows the node's kind, as for the list refusal above. Checking the lines alone would pass a screen whose indicator never started, so the run also compares the labels that show the pull counts and the insets.

## Web run (#990)

The script reads `PUDU_IOS_ONLY` to narrow a run to named parts. The accepted names are the example names, `foreign`, `refusals` and `matrix`. When it is unset, the run includes every part.

The Viewer example, `examples/mobile/Viewer.pudu` ([[Viewer Example]]), runs with `PUDU_UI_WEB_TEST` set. The label must read `Loaded: true`, and the self-test must print `PUDU_WEB loaded yes`.

Refusal: a LOAD sent to a label node is refused with `loaded a page into a node that is not a web view:` followed by the node id.

## Pickers and system touches (#991)

Picker run: [[Picker Example]] runs with no self-test interaction, and its labels are checked at rest (each answer shows its empty form, `none` or `0`). Refusal: RECORD sent with the word 2 is refused with `set recording to`.

## System sheets (#994)

Outbox run: [[Outbox Example]] runs with no self-test interaction, and its labels are checked at rest (each reads `none`).

## Services run (#989)

The Toolbox example, `examples/mobile/toolbox/Toolbox.pudu` ([[Toolbox Example]]), runs with `PUDU_UI_SERVICES_TEST` set and `PUDU_UI_SELFTEST` set to `0`. The script waits for the labels `Battery: <level or unknown>`, `Authenticated: false` (the simulator has no passcode), `Spoke: true` and `Motion: none` (the simulator has no accelerometer).

The layout line `PUDU_SERVICES authenticated yes powered yes spoke yes` reports that an answer was queued for each request, whatever its value. The layout filter includes `SERVICES`.

Refusals: a stream whose BRIGHTNESS word is 101 is refused with `pudu: a view stream set brightness to 101`, and an ORIENTATION code of 3 with `pudu: a view stream locked unknown orientation 3`.

## Incoming links run (#978)

The Links app, `examples/mobile/links/Links.pudu` ([[Links Example]]), also runs with `PUDU_UI_LINK_TEST` set to an https universal link. The URL is delivered through the application delegate's `continueUserActivity` path as a constructed web-browsing NSUserActivity, and the label must show that URL. The custom-scheme run is unchanged: it opens the URL through the system and the label shows it.

Resolved Grill Log: a universal link arrives through a user activity and never through openURL, so the run covers the user-activity path that the associated-domains entitlement depends on.

## Named accessibility actions

The Showcase check expects `actions=Clear gestures` on the `PUDU_ACCESS` line, the names the gesture label offers. See [[Native Showcase Example]] and [[iOS Host Capability Test]].

## Run deadline and slow launches

A job past its `timeout-minutes` is cancelled and its log is discarded, which left stalled shards with no evidence. The harness stops itself after `PUDU_IOS_DEADLINE_MS` (default 30 minutes), printing the step it was in (`currentStep`, set by `run` and by each launch). Timers fire only between synchronous calls, so the deadline sits one blocked launch (`simulatorTimeout`) below the job limit. Every `simctl launch` goes through `timedLaunch`, and any launch slower than a minute prints a `SLOW` line even when it passes. Resolved Grill Log: raising the job limit was rejected, because it hides the stall rather than locating it.
