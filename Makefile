APP = build/Stutter.app
SWIFT = xcrun swiftc -swift-version 5 -target $(shell uname -m)-apple-macosx14.0 -module-cache-path build/cache

.PHONY: all run test
all: $(APP)/Contents/MacOS/Stutter

$(APP)/Contents/MacOS/Stutter: Sources/*.swift Info.plist Makefile
	mkdir -p $(APP)/Contents/MacOS
	cp Info.plist $(APP)/Contents/
	$(SWIFT) -O Sources/*.swift -o $@
	codesign --force --sign - $(APP)

run: all
	open $(APP)

test:
	mkdir -p build
	$(SWIFT) Sources/Metrics.swift Tests/main.swift -o build/tests
	build/tests
