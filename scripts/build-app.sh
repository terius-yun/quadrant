#!/bin/bash
# Builds build/Quadrant.app, with its widget extension, from the Swift package (no Xcode project).
set -euo pipefail
cd "$(dirname "$0")/.."

# Both Apple silicon and Intel, in one app.
ARCHS=(--arch arm64 --arch x86_64)
swift build -c release "${ARCHS[@]}"
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)"
APP=build/Quadrant.app
EXT="$APP/Contents/PlugIns/QuadrantWidget.appex"
TMP=build/intermediates
TRIPLE="$(uname -m)-apple-macos15.0"

rm -rf "$APP" "$TMP"
mkdir -p "$APP/Contents/MacOS" "$EXT/Contents/MacOS" "$EXT/Contents/Resources" "$TMP"
cp "$BIN/Quadrant" "$APP/Contents/MacOS/Quadrant"
cp "$BIN/QuadrantWidget" "$EXT/Contents/MacOS/QuadrantWidget"
# The icon is drawn by scripts/make-icon.swift and kept in the repository.
mkdir -p "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# English is the text in the code; Korean is a strings file. The widget needs its own copy.
for LANGUAGE in en ko; do
    cp -R "Resources/$LANGUAGE.lproj" "$APP/Contents/Resources/"
    cp -R "Resources/$LANGUAGE.lproj" "$EXT/Contents/Resources/"
done

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key><array><string>en</string><string>ko</string></array>
    <key>CFBundleIdentifier</key><string>app.quadrant.Quadrant</string>
    <key>CFBundleName</key><string>Quadrant</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleDisplayName</key><string>Quadrant</string>
    <key>CFBundleExecutable</key><string>Quadrant</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>CFBundleURLTypes</key>
    <array>
        <dict>
            <key>CFBundleURLName</key><string>app.quadrant.Quadrant</string>
            <key>CFBundleURLSchemes</key><array><string>quadrant</string></array>
        </dict>
    </array>
</dict>
</plist>
PLIST

cat > "$EXT/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key><array><string>en</string><string>ko</string></array>
    <key>CFBundleIdentifier</key><string>app.quadrant.Quadrant.Widget</string>
    <key>CFBundleName</key><string>Quadrant</string>
    <key>CFBundleDisplayName</key><string>Quadrant</string>
    <key>CFBundleExecutable</key><string>QuadrantWidget</string>
    <key>CFBundlePackageType</key><string>XPC!</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>NSExtension</key>
    <dict>
        <key>NSExtensionPointIdentifier</key><string>com.apple.widgetkit-extension</string>
    </dict>
</dict>
</plist>
PLIST

# The widget's button and its quadrant picker are App Intents, which the system only finds through
# a Metadata.appintents bundle. Xcode makes one while building; here the widget's sources are
# compiled once more just for the constant values that tool reads.
swiftc -parse-as-library -target "$TRIPLE" -application-extension -module-name QuadrantWidget -swift-version 5 \
  -c -wmo -I "$BIN/Modules" -I "$BIN" Sources/QuadrantWidget/*.swift \
  -emit-const-values-path "$TMP/QuadrantWidget.swiftconstvalues" \
  -Xfrontend -const-gather-protocols-file -Xfrontend scripts/appintents-protocols.json \
  -o "$TMP/QuadrantWidget.o"
ls "$PWD"/Sources/QuadrantWidget/*.swift > "$TMP/sources.txt"
echo "$PWD/$TMP/QuadrantWidget.swiftconstvalues" > "$TMP/constvalues.txt"
xcrun appintentsmetadataprocessor --output "$EXT/Contents/Resources" \
  --toolchain-dir "$(dirname "$(dirname "$(dirname "$(xcrun --find swiftc)")")")" \
  --module-name QuadrantWidget --sdk-root "$(xcrun --show-sdk-path)" \
  --xcode-version "$(xcodebuild -version | awk '/Build version/{print $3}')" \
  --platform-family macOS --deployment-target 15.0 --target-triple "$TRIPLE" \
  --source-file-list "$TMP/sources.txt" --swift-const-vals-list "$TMP/constvalues.txt" --force \
  > "$TMP/appintents.log" 2>&1 || { cat "$TMP/appintents.log"; exit 1; }
test -d "$EXT/Contents/Resources/Metadata.appintents" || { cat "$TMP/appintents.log"; echo "No App Intents metadata was produced"; exit 1; }

# Inside out: the extension with its sandbox entitlements first, then the app around it.
codesign --force --sign - --entitlements scripts/widget.entitlements "$EXT"
codesign --force --sign - "$APP"
echo "Built $APP"
