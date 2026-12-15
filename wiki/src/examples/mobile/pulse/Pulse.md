# Pudu Pulse (iOS/Android Social Showcase App)

- Mirror: `examples/mobile/pulse/Pulse.pudu`
- Manifest: `examples/mobile/pulse/pudu.toml`
- Icon: `examples/mobile/pulse/assets/icon.png`

## Purpose

Full-stack production showcase app exercising Pudu Native end-to-end on iOS Simulator:
- Custom 1024x1024 Pudu `"p"` icon staged via `pudu.toml` (`AppIcon60x60@2x.png` / `@3x.png`)
- 4-tab native UI (`Navigation.Tabbed`) + push detail route + native `PageSheet` composer
- Sandboxed WAL-mode SQLite persistence (`Std.Mobile.Database` + `Std.Mobile.FileSystem`) merged with live external HTTPS JSON (`Std.Mobile.Resource` + `Std.Json`)
- OAuth 2.0 + PKCE `S256` (`Std.Mobile.AuthSession`), Sign in with Apple (`Std.Mobile.AppleAuth`), biometric unlock (`Std.Mobile.Auth`), and iOS Keychain (`Std.Mobile.Storage.Secure`)
- Unified permissions (`Std.Mobile.Permission`), hardware & telemetry (`Application`, `Diagnostics`, `Cellular`, `Device`, `Torch`, `Scan`, `Push`, `QuickActions`, `ScreenCapture`, `System.printHtml`, `Media.speak`, `Media.pickImage`)

## Grill Log

- **Q:** Does this app compile and link as a real `ios-simulator-arm64` `.app` bundle with custom icon and launch cleanly on iOS Simulator?
  **A:** Verified end-to-end via `pudu build --target ios-simulator-arm64` and `xcrun simctl install` / `launch`.

## Referenced by

[[Examples Map]]
