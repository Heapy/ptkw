WORKSPACE   := ptkw.xcworkspace
SCHEME      := ptkw
BUNDLE_ID   := io.heapy.ptkw
SIM_NAME    ?= iPhone 17 Pro
CONFIG      ?= Debug
DERIVED     := build
APP         := $(DERIVED)/Build/Products/$(CONFIG)-iphonesimulator/ptkw.app

.PHONY: all gen project pods build install launch run clean help

all: run

help:
	@echo "Targets:"
	@echo "  gen      - regenerate .xcodeproj (xcodegen) + reintegrate Pods"
	@echo "  build    - build for iOS Simulator ($(SIM_NAME))"
	@echo "  install  - install to booted simulator"
	@echo "  launch   - launch on booted simulator"
	@echo "  run      - build + install + launch (default)"
	@echo "  clean    - remove derived data"
	@echo ""
	@echo "Override SIM_NAME=… or CONFIG=Release as needed."

# xcodegen wipes the .xcodeproj, which removes CocoaPods integration.
# Always follow it with `pod install`.
gen project:
	xcodegen generate
	pod install

pods:
	pod install

build:
	xcodebuild -workspace $(WORKSPACE) -scheme $(SCHEME) \
		-configuration $(CONFIG) -sdk iphonesimulator \
		-destination 'platform=iOS Simulator,name=$(SIM_NAME)' \
		-derivedDataPath $(DERIVED) \
		build

install: build
	xcrun simctl install booted $(APP)

launch:
	xcrun simctl launch booted $(BUNDLE_ID)

run: install launch

clean:
	rm -rf $(DERIVED)
