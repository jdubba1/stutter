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

.PHONY: acoustic
acoustic:
	mkdir -p build
	test -d build/ant || git clone --no-checkout https://github.com/Desert-Ant-Labs/desert-ant-core.git build/ant
	test "$$(git -C build/ant rev-parse HEAD)" = ce97b51a4b2eb2b61f76e82d3a6bd42b5e75ac5a && test -f build/ant/Package.swift || git -C build/ant checkout --detach ce97b51a4b2eb2b61f76e82d3a6bd42b5e75ac5a
	swift run -c release Probe
	swift build -c release --product Stutter
	mkdir -p build/Stutter-Audio.app/Contents/MacOS
	cp Info.plist build/Stutter-Audio.app/Contents/
	plutil -replace LSMinimumSystemVersion -string 15.0 build/Stutter-Audio.app/Contents/Info.plist
	cp .build/release/Stutter build/Stutter-Audio.app/Contents/MacOS/
	codesign --force --sign - build/Stutter-Audio.app
	codesign --verify --strict build/Stutter-Audio.app
