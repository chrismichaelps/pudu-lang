# Native Plugins

When an application needs a platform SDK, hardware peripheral, or custom native view that is not part of `Std.Mobile`, you can package it as a standalone Pudu native plugin. Native plugins require zero compiler changes: the Pudu toolchain discovers them from your `pudu.toml` dependency graph, compiles their native sources, merges their platform manifests, and links them into the final app bundle automatically.

## Scaffolding a plugin

Create a new plugin package with `pudu plugin init` (or `pudu init --plugin`):

```sh
pudu plugin init pudu-biometrics
```

This generates a complete, self-contained package:

- `pudu.toml` — declares `[package]`, `[unstable] features = ["mobile"]`, `[native.ios]`, and `[native.android]`
- `src/<Module>.pudu` — typed Pudu wrapper calling `Std.Mobile.Plugin`
- `test/<Module>Test.pudu` — unit tests runnable with `pudu test`
- `native/ios/` — Objective-C (`.m`) or Swift (`.swift`) plugin implementation
- `native/android/` — Java (`.java`) plugin implementation

## Declaring native assets in `pudu.toml`

A plugin declares its native sources, prebuilt libraries, and manifest fragments in `pudu.toml`:

```toml
[package]
name = "pudu-camera-pro"
version = "0.1.0"

[unstable]
features = ["mobile"]

[native.ios]
sources = ["native/ios/CameraProPlugin.m"]
swift-sources = ["native/ios/CameraProBridge.swift"]
headers = ["native/ios"]
frameworks = ["AVFoundation", "CoreMedia"]
weak-frameworks = []
libraries = []
xcframeworks = ["native/ios/Vendor.xcframework"]
info-plist = "native/ios/Info.fragment.plist"
entitlements = "native/ios/Entitlements.fragment.plist"

[native.android]
sources = ["native/android/com/example/CameraProPlugin.java"]
manifest = "native/android/AndroidManifest.fragment.xml"
aars = ["native/android/vendor.aar"]
jars = ["native/android/helper.jar"]
native-libs = ["native/android/jniLibs"]
permissions = ["android.permission.CAMERA"]
```

When an application imports a module from that package, the build system:

1. **Prunes unreachable plugins**: only packages actually imported by the app are compiled and linked.
2. **Caches compiled objects**: Objective-C, Swift, and Java compilation units are hashed with their headers and cached across builds.
3. **Selects prebuilt slices**: `.xcframework` slices are chosen automatically for simulator vs. device; `.aar` archives are unpacked for classes, JNI `.so` libraries, and manifest fragments.
4. **Merges metadata**: `Info.plist`, entitlements, and `AndroidManifest.xml` fragments are merged into the generated app bundle.

## Calling plugins from Pudu

`Std.Mobile.Plugin` provides an agnostic request/response and event bus plus custom native view mounting:

- `Plugin.call(plugin, method, payload, onResult)` — invokes a native method asynchronously and delivers the UTF-8 result or error back as a Pudu message.
- `Plugin.subscribe(plugin, event, onEvent)` — listens for unsolicited native events (for example, push tokens, BLE notifications, or deep links).
- `Plugin.createView(plugin, viewType, props)` and `Plugin.setViewProp(viewId, key, value)` — embeds custom `UIView` or `android.view.View` instances directly inside a Pudu view tree.

## Native plugin contract (API v1)

### iOS (`pudu_ios_plugin.h`)

iOS plugins implement `PuduPluginV1` and register themselves with `pudu_register_plugin(&plugin)` inside a `__attribute__((constructor))` function:

- `call(method, payload, req_id)` — handle calls and reply via `pudu_plugin_reply(req_id, ok, payload)`
- `create_view` / `set_view_prop` / `destroy_view` — optional custom `UIView` factory
- `on_open_url`, `on_lifecycle`, `on_push_token` — optional application lifecycle hooks
- `pudu_plugin_view_controller()` — retrieve the active root `UIViewController` for presenting native sheets or SDK flows

### Android (`PuduPlugin.java`)

Android plugins implement the `PuduPlugin` interface and register via `PuduPluginRegistry.register(new MyPlugin())`:

- `call(method, payload, reqId, host)` — handle calls and reply via `host.reply(reqId, ok, payload)`
- `createView` / `setViewProp` / `destroyView` — optional custom `android.view.View` factory
- `onActivityResult`, `onPermissionResult`, `onNewIntent`, `onLifecycle` — optional `Activity` lifecycle hooks
