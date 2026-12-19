APP = dist/FoldBar.app
BIN = $(APP)/Contents/MacOS/FoldBar
SRC = $(wildcard Sources/*.swift)
TEST_SRC = Sources/Folding.swift Sources/LaunchAtLogin.swift Tests/FoldingTests.swift
FLAGS = -swift-version 6 -target arm64-apple-macosx27.0
VERSION := $(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)
ZIP = dist/FoldBar-$(VERSION)-macOS-arm64.zip
CHECKSUMS = dist/SHA256SUMS.txt

.PHONY: all test install run zip release clean
all: $(BIN)

.build:
	mkdir -p .build

.build/FoldBar.icns: Tools/DrawIcon.swift | .build
	mkdir -p .build/FoldBar.iconset
	xcrun swift $< .build/FoldBar.iconset
	iconutil -c icns -o $@ .build/FoldBar.iconset

$(BIN): $(SRC) Resources/Info.plist .build/FoldBar.icns Makefile
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Resources/Info.plist $(APP)/Contents/
	cp .build/FoldBar.icns $(APP)/Contents/Resources/
	xcrun swiftc $(FLAGS) -O $(SRC) -o $@
	codesign --force --sign - $(APP)
	codesign --verify --strict $(APP)

test: | .build
	xcrun swiftc $(FLAGS) $(TEST_SRC) -o .build/FoldingTests
	.build/FoldingTests

install: all
	@test ! -e /Applications/FoldBar.app || { echo "已有 /Applications/FoldBar.app，请先移走旧版。"; exit 1; }
	ditto $(APP) /Applications/FoldBar.app

run:
	@test -d /Applications/FoldBar.app || $(MAKE) install
	open /Applications/FoldBar.app

zip: all
	ditto -c -k --keepParent --norsrc --noqtn $(APP) $(ZIP)
	unzip -tq $(ZIP)

release: test zip
	cd dist && shasum -a 256 $(notdir $(ZIP)) > SHA256SUMS.txt
	cat $(CHECKSUMS)

clean:
	rm -rf .build dist
