# Card Locker
SIM ?= iPhone 18 Pro
DEVICE ?=
BUILD := /tmp/card-locker-build
BUNDLE := com.dmetzger57.cardlocker

DIST := dist
ARCHIVE := $(DIST)/CardLocker.xcarchive

.PHONY: check checks check-version check-license archive upload build project icon sim demo demo-video devices install version user-guide tech-note

check: check-version check-license checks build

check-version:       ## VERSION/BUILD match the Xcode project and CHANGELOG.md
	scripts/check_version.sh

check-license:       ## the license in Settings › About matches LICENSE
	scripts/check_license.sh

version:             ## set the version and bump the build number: make version V=0.2
	scripts/set_version.sh $(V)

checks:              ## core self-checks (crypto, vault, store, keywords) on the Mac
	cd CardLockerKit && swift run Checks

build:               ## compile the app for the Simulator without signing
	xcodebuild -project CardLocker.xcodeproj -scheme CardLocker -destination 'generic/platform=iOS Simulator' \
	  -derivedDataPath $(BUILD) CODE_SIGNING_ALLOWED=NO build -quiet

project:             ## regenerate CardLocker.xcodeproj after changing make_xcodeproj.py or VERSION
	python3 make_xcodeproj.py

icon:
	swift scripts/make_icon.swift App/Assets.xcassets/AppIcon.appiconset/AppIcon.png

sim:                 ## build, install and open in the Simulator
	xcrun simctl boot "$(SIM)" 2>/dev/null || true
	open -a Simulator
	xcodebuild -project CardLocker.xcodeproj -scheme CardLocker -destination 'platform=iOS Simulator,name=$(SIM)' \
	  -derivedDataPath $(BUILD) build -quiet
	xcrun simctl install "$(SIM)" $(BUILD)/Build/Products/Debug-iphonesimulator/CardLocker.app
	xcrun simctl launch "$(SIM)" $(BUNDLE)

demo: sim            ## Simulator with sample cards, PIN 123456 (Debug builds only)
	xcrun simctl terminate "$(SIM)" $(BUNDLE) 2>/dev/null || true
	xcrun simctl launch "$(SIM)" $(BUNDLE) -demo

devices:
	xcrun devicectl list devices

install:             ## build, install and open on a connected iPhone: make install DEVICE=<id from make devices>
	@test -n "$(DEVICE)" || (echo "Set DEVICE=<identifier> (see make devices)"; exit 1)
	xcodebuild -project CardLocker.xcodeproj -scheme CardLocker -configuration Release -destination 'id=$(DEVICE)' \
	  -derivedDataPath $(BUILD) -allowProvisioningUpdates build -quiet
	xcrun devicectl device install app --device $(DEVICE) $(BUILD)/Build/Products/Release-iphoneos/CardLocker.app
	xcrun devicectl device process launch --device $(DEVICE) $(BUNDLE)

user-guide:          ## build docs/USER_GUIDE.pdf from docs/USER_GUIDE.md (needs Google Chrome)
	scripts/md_to_pdf.py docs/USER_GUIDE.md

tech-note:           ## build docs/TECH_NOTE_SECURITY.pdf from its Markdown (needs Google Chrome)
	scripts/md_to_pdf.py docs/TECH_NOTE_SECURITY.md

demo-video:          ## record docs/card-locker-demo.mp4 (UI test tour in a dedicated Simulator, with captions)
	scripts/demo_video.sh

archive: check       ## App Store archive (Release, signed with your paid team) into dist/
	xcodebuild -project CardLocker.xcodeproj -scheme CardLocker -configuration Release \
	  -destination 'generic/platform=iOS' -archivePath $(ARCHIVE) -allowProvisioningUpdates archive -quiet
	@echo "Archived $(ARCHIVE). Validate/upload it in Xcode › Organizer, or run make upload."

upload:              ## upload the archive to App Store Connect (needs the app record to exist)
	@# system tools first: Xcode's packaging step fails ("Copy failed") with Homebrew's rsync
	PATH="/usr/bin:/bin:/usr/sbin:/sbin:$$PATH" xcodebuild -exportArchive -archivePath $(ARCHIVE) -exportOptionsPlist ExportOptions.plist \
	  -exportPath $(DIST)/export -allowProvisioningUpdates
