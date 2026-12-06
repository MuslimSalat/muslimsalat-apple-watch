# Apple Watch app. `make test` runs the core tests on this Mac, `make test-watch` in the watch simulator.
SIM ?= Apple Watch Series 12 (46mm)
.PHONY: build test test-watch designs
build:
	xcodebuild -project MuslimSalatWatch.xcodeproj -scheme MuslimSalatWatch -destination 'platform=watchOS Simulator,name=$(SIM)' -derivedDataPath build build
test:
	cd Core && swift test
test-watch:
	cd Core && xcodebuild test -scheme SalatCore -destination 'platform=watchOS Simulator,name=$(SIM)' -derivedDataPath ../build/core
designs:
	./design/export.sh
