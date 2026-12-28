# TigerCat
#
#   make            pick a build automatically:
#                     - "legacy" when the Mac OS X 10.4 Universal SDK is
#                       installed (Xcode 2.5 on Tiger, Xcode 3.x on Leopard)
#                     - "modern" otherwise (current Xcode command line tools)
#   make legacy     PowerPC + Intel 32-bit, runs on Mac OS X 10.4 - macOS 10.14
#   make modern     Intel 64-bit + Apple Silicon, runs on macOS 10.13 and later
#   make run        build and launch
#   make clean      delete the build folder
#
# Only GNU make 3.80 features are used so Tiger's make can run this file.

APP_NAME  = TigerCat
EXEC      = TigerCat
BUILD_DIR = build
APP       = $(BUILD_DIR)/$(APP_NAME).app

SOURCES = Sources/main.m \
          Sources/RCAboutWindow.m \
          Sources/RCAppDelegate.m \
          Sources/RCImage.m \
          Sources/RCLoginItem.m \
          Sources/RCRunner.m \
          Sources/RCSystemMonitor.m

LEGACY_SDK ?= /Developer/SDKs/MacOSX10.4u.sdk

CFLAGS_COMMON  = -std=gnu99 -O2 -Wall -Wno-deprecated-declarations -ISources
LDFLAGS_COMMON = -framework Cocoa

.PHONY: all legacy modern app run clean

ifeq ($(wildcard $(LEGACY_SDK)),)
all: modern
else
all: legacy
endif

legacy:
	$(MAKE) app \
	  CC="$${CC:-gcc-4.0}" \
	  ARCHFLAGS="-arch ppc -arch i386" \
	  SDKFLAGS="-isysroot $(LEGACY_SDK) -Wl,-syslibroot,$(LEGACY_SDK) -mmacosx-version-min=10.4" \
	  MINOS=10.4.0

modern:
	$(MAKE) app \
	  CC="$${CC:-clang}" \
	  ARCHFLAGS="-arch x86_64 -arch arm64" \
	  SDKFLAGS="-isysroot `xcrun --show-sdk-path` -mmacosx-version-min=10.13" \
	  MINOS=10.13.0 \
	  SIGN=1

app:
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	$(CC) $(ARCHFLAGS) $(SDKFLAGS) $(CFLAGS_COMMON) $(SOURCES) $(LDFLAGS_COMMON) \
	  -o "$(APP)/Contents/MacOS/$(EXEC)"
	sed "s/@MINOS@/$(MINOS)/" Resources/Info.plist.in > "$(APP)/Contents/Info.plist"
	printf 'APPL????' > "$(APP)/Contents/PkgInfo"
	cp Resources/TigerCat.icns Resources/AboutIcon.png "$(APP)/Contents/Resources/"
	cp LICENSE NOTICE "$(APP)/Contents/Resources/"
	cp -R Resources/Runners "$(APP)/Contents/Resources/"
	cp -R Resources/*.lproj "$(APP)/Contents/Resources/"
	if [ -n "$(SIGN)" ] && [ -x /usr/bin/codesign ]; then \
	  /usr/bin/codesign --force --sign - "$(APP)"; \
	fi
	@echo "Built $(APP)"

run: all
	open "$(APP)"

clean:
	rm -rf "$(BUILD_DIR)"
