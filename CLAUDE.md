# ptkw

iOS app (Portuguese↔Russian/English helper) using SwiftUI, Speech (Microsoft Cognitive Services), Vision, and a translator/assist client. Bundle id `io.heapy.ptkw`.

## Build & run

Use the `Makefile` — it wraps the correct sequence:

```
make gen     # xcodegen generate + pod install
make run     # build + install + launch on the booted simulator
```

Override target sim with `SIM_NAME='iPhone 16'`, config with `CONFIG=Release`.

**Critical:** `xcodegen generate` rewrites `ptkw.xcodeproj` from scratch, which wipes the CocoaPods integration (Embed Frameworks build phase, `libPods-ptkw.a` link, copy-resources script). Always follow it with `pod install`. `make gen` does both.

If the app crashes at launch with `Library not loaded: @rpath/MicrosoftCognitiveServicesSpeech.framework/...`, the Pods integration was lost — run `make gen`.

## Project layout

- `project.yml` — xcodegen spec; sources at `ptkw/`, configs in `Config/`, Info.plist at `ptkw/Resources/Info.plist` (`GENERATE_INFOPLIST_FILE: NO`).
- `Config/{Debug,Release}.xcconfig` — include `Pods-ptkw.*.xcconfig` and `Secrets.xcconfig`. `Secrets.xcconfig` is gitignored; copy from `Secrets.xcconfig.example`.
- `ptkw/App/RootView.swift` — `TabView` with Text / Photo / History / Settings tabs.
- `ptkw/{TextMode,PhotoMode,History,Settings,Shared}/` — feature folders.
- `ptkw/Resources/Assets.xcassets/AppIcon.appiconset/` — app icon (`icon-1024.png`, RGB no alpha).

## SwiftUI gotchas in this codebase

- **Don't use `ToolbarItemGroup(placement: .bottomBar)` inside a `NavigationStack` that's hosted in a `TabView`** — the toolbar renders underneath the tab bar and is invisible. Use `.safeAreaInset(edge: .bottom) { … }` with a custom `HStack` and `.background(.bar)` instead. See `PhotoMode/PhotoModeView.swift` for the pattern.

## UI testing / inspection

`.maestro/` has Maestro flows. To inspect a running simulator UI:

```
maestro hierarchy            # full a11y tree with bounds
xcrun simctl io booted screenshot /path/to/out.png
```

Use `booted` keyword instead of UDIDs so commands work across simulator changes.
