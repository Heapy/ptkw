# Maestro tests

These flows cover the simulator-safe app shell and avoid network-backed actions
such as speech, translation, OCR, and dictionary lookup.

Build and install the iOS simulator app before running the flows:

```sh
xcodegen generate
pod install

xcodebuild -workspace ptkw.xcworkspace \
  -scheme ptkw \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath /tmp/ptw-derived \
  build

xcrun simctl install booted \
  /tmp/ptw-derived/Build/Products/Debug-iphonesimulator/ptkw.app
```

Run the suite:

```sh
maestro --platform ios test .maestro
```

Run a single flow:

```sh
maestro --platform ios test .maestro/text_entry.yaml
```
