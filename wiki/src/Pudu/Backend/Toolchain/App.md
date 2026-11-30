---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Toolchain/App.hs"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, toolchain, mobile, ios]
aliases: [Backend Toolchain App]
---

# Backend Toolchain App

## Purpose and interface

Builds a runnable application bundle for a native target from a Pudu program. The
bundle is the program's static library ([[Backend Toolchain Library]]) linked with the
embedded iOS host ([[iOS Host Adapter]]), a generated `Info.plist`, and an ad-hoc
signature. The compiler writes the bundle; it never runs on the device.

```haskell
data AppRequest = AppRequest
  { appSource :: !Text, appOutput :: !FilePath, appTarget :: !NativeTarget
  , appExports :: ![Text], appName :: !Text, appIdentifier :: !Text }

compileApp :: AppRequest -> IO (Either ToolchainFailure Text)
infoPlist :: Text -> Text -> Text -> Text
bundleIdentifier :: Text -> Text
```

## Algorithm and invariants

- Before step 1, the installed Xcode and the simulator SDK are probed
  ([[Backend Toolchain Probe]]) and assessed against [[Backend Ledger]] with today's
  date and the Development purpose. A refusing finding fails the build with
  `ToolchainOutsideLedger`; warning findings are returned with the build's warnings.
- The minimum system version in `Info.plist` is the ledger's deployment target, passed in
  as the third argument of `infoPlist`.
- Only the simulator SDK is built. Any other target, including a device target, is
  `ToolchainTargetUnbuilt` before any tool runs.
- SDK paths and tools come from [[Backend Toolchain Library]] (`appleTools` and
  `invoke`), so SDK resolution and tool invocation match the library build.
- In a temporary directory beside the output:
  1. The program's static library and header are built with `compileLibrary`, using
     `appExports` as the exported prototypes.
  2. The embedded iOS host (`pudu_ios_host.m` + headers) is compiled once into an
     app-independent object file `pudu_ios_host.o` and cached via
     [[Backend Toolchain Cache]] keyed by compiler version, SDK root, target triple,
     and embedded host sources.
  3. The SDK's own clang links the cached `pudu_ios_host.o` and `libprogram.a` into
     `<Name>.app/<Name>` with `-fobjc-arc`, the simulator target triple, the system
     root, the libraries the program declares, and `-framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -framework ImageIO -framework CoreText`.
     root, the libraries the program declares, and `-framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -framework ImageIO`.
     root, the libraries the program declares, and `-framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -framework ImageIO -framework Network -framework LocalAuthentication -framework UserNotifications`.
  4. `Info.plist` is written from `infoPlist appName appIdentifier`.
  4. `Info.plist` is written from `infoPlist appName appIdentifier`.
  4. `Info.plist` is written from `infoPlistWithConfig appName appIdentifier appConfig` (falling back to defaults when `[app]` is absent), and Apple's `PrivacyInfo.xcprivacy` is written into the bundle with required API reason declarations.
  5. The bundle is signed ad hoc with `codesign --force --sign -`.
  5. The bundle is signed ad hoc with `codesign --force --sign -`.
  5. The bundle is signed with `codesign` (using `PUDU_IOS_SIGN_IDENTITY`, defaulting to ad-hoc `-`, with `--entitlements` when entitlements are declared and `embedded.mobileprovision` when `PUDU_IOS_PROVISIONING_PROFILE` is set). When `releaseIcon` is provided, `AppIcon60x60@2x.png` / `@3x.png` and `CFBundleIcons` are bundled.
- `infoPlist` writes the bundle identifier, the executable name, the application name,
  package type `APPL`, version `1` and short version `1.0`, minimum system from [[Backend Ledger]] (`15.0` today), the
  `iPhoneSimulator` platform, the iPhone and iPad device families, and an empty launch
  screen. It sets the Boolean `CADisableMinimumFrameDurationOnPhone` to true to enable
  higher-rate Core Animation timing hints on capable iPhones. Every text value is escaped for XML.
- `bundleIdentifier name` is `org.pudu.` followed by the name with every character
  outside ASCII letters, digits, `-` and `.` replaced by `-`.
- Compiler, linker and signer output is returned as the warnings text, as in
  [[Backend Toolchain Library]].
- Publish the signed staging bundle on macOS with an exclusive rename. An occupied
  destination produces `E6006` and names the output path. If two builds race, only one
  can publish there.

## Negative Logic

- No device application: it needs a signing identity the machine's owner chooses, so
  a device target is refused as a target not yet built.
- No Android target.
- No partial bundle at the output path: a failed stage leaves the output untouched.
- An existing output path is refused. Select a free path or move the previous bundle
  before rebuilding.

## Dependencies and consumers

[[Backend Toolchain Library]], [[Backend Native Target]], [[Native Toolchain Host Sources]],
[[Backend Toolchain Process]]. Consumed by [[Pudu CLI]] through `pudu build --app`, and by
the simulator run [[iOS Simulator Run]].

## Resolved Grill Log

- **Q:** Does bundle opt-in set a refresh rate? **A:** Core Animation still selects the rate
  for the display and content. This key permits higher-rate hints. See [[Pudu Native iOS UI]].

- **Q:** Why embed the host instead of shipping it as a data file? **A:** The release
  archive stages only library sources, and an embedded host always matches the compiler
  that wrote the program. _Rejected:_ a host file looked up beside the library.
- **Q:** Does an `.app` suffix authorize deleting an existing directory? **A:** No.
  Publish only to a vacant path, with exclusivity enforced by the macOS rename.
  _Rejected:_ recursive deletion or a separate existence check before an ordinary rename.
- **Q:** Why only the simulator? **A:** A device application must be signed with an
  identity the machine's owner chooses; that arrives with signed store builds.
  _Rejected:_ guessing an identity.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Native App Delivery]] · [[Native App Tests]] · [[iOS Host Adapter]] · [[Native Mobile Targets]]

## iOS layout staging (#919)

Resolved Grill Log: materialize the embedded layout header alongside the host translation unit in the existing include directory and link CoreGraphics for the geometry checks. No second compiler invocation is needed. See [[iOS Host Layout]].

- **Q:** Why link QuartzCore? **A:** The host reads the media clock for first-frame timing and self-test deadlines, and display-link frame pacing needs the same framework.
