# Mobile Applications

Pudu compiles directly to native iOS (UIKit) and Android (Android Views) applications from one codebase. There is no embedded browser or scripting bridge: your application compiles to C11, links into a native static library or JNI shared library, and drives native platform views through a compact binary command stream.

Mobile APIs live under `Std.Mobile.*` and are gated behind the `mobile` unstable feature while the surface stabilizes:

```toml
[unstable]
features = ["mobile"]
```

## Creating a mobile project

Scaffold a new mobile project with `pudu init --mobile`, or initialize a platform target directly:

```sh
pudu init my-app --mobile
# or per platform:
pudu ios init my-app --bundle-id com.example.myapp
pudu android init my-app --package-id com.example.myapp
```

The generated `pudu.toml` declares the application identity, entry module, and permissions:

```toml
[package]
name = "my-app"
version = "0.1.0"

[unstable]
features = ["mobile"]

[app]
name = "My App"
bundle-id = "com.example.myapp"
entry = "src/Main.pudu"

[app.permissions]
camera = "Capture photos inside the app."
```

## Model, Update, View

A Pudu mobile application follows a pure Model-Update-View loop in `Std.Mobile.App`:

- **Model**: an immutable record holding application state.
- **Message**: a sum type describing every event the screen can produce.
- **Update**: `(Model, Msg) -> (Model, Array[Command])`, returning the next model and any side-effect commands (HTTP requests, haptics, storage, navigation, or plugin calls).
- **View**: `(Model) -> View`, returning a declarative tree of native views (`VStack`, `HStack`, `Text`, `Button`, `TextField`, `ScrollView`, `List`, `SectionList`, `Image`, `Sheet`, `Tabs`, and more).

When the model changes, the runtime diffs the view tree and emits only the minimal native UIKit or Android View mutations needed to update the screen.

## Platform services and sensors

`Std.Mobile` ships typed modules for common device capabilities without requiring custom native code:

- **Navigation & presentation**: `Std.Mobile.Nav`, `Std.Mobile.Sheet`, `Std.Mobile.Dialog`, `Std.Mobile.Tabs`, `Std.Mobile.DeepLink`, `Std.Mobile.Route`
- **Input & gestures**: `Std.Mobile.Gesture`, `Std.Mobile.Keyboard`, `Std.Mobile.Focus`, `Std.Mobile.Haptics`
- **Storage & security**: `Std.Mobile.Preferences`, `Std.Mobile.SecureStorage`, `Std.Mobile.Biometrics`, `Std.Mobile.FilePicker`, `Std.Mobile.Share`
- **Hardware & media**: `Std.Mobile.Camera`, `Std.Mobile.Audio`, `Std.Mobile.Location`, `Std.Mobile.Sensors`, `Std.Mobile.Permissions`, `Std.Mobile.Notifications`
- **Styling & layout**: `Std.Mobile.Style`, `Std.Mobile.Theme`, `Std.Mobile.Layout`, `Std.Mobile.Animation`, `Std.Mobile.Icons`, `Std.Mobile.Accessibility`

## Building and running

Run directly on a booted iOS Simulator or connected Android emulator/device:

```sh
pudu ios run
pudu android run
```

For fast local iteration, `pudu ios run` builds the simulator binary with `-O0` by default and caches compiled native objects under `~/.cache/pudu/`. Release and device builds (`--release`, `--device`, or `PUDU_OPTIMIZE=1`) compile with `-Os`.
