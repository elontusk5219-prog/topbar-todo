#!/bin/bash
# 构建并打包成可双击运行的 .app(隐藏 Dock 图标、ad-hoc 签名)。
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="TopBar Todo"
EXEC_NAME="TopBarTodo"
BUNDLE_ID="com.local.topbartodo"
APP_DIR="TopBarTodo.app"

echo "==> swift build -c release"
swift build -c release --product "$EXEC_NAME"

BIN_DIR="$(swift build -c release --product "$EXEC_NAME" --show-bin-path)"
BIN_PATH="$BIN_DIR/$EXEC_NAME"

echo "==> 组装 $APP_DIR"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"
cp "$BIN_PATH" "$APP_DIR/Contents/MacOS/$EXEC_NAME"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key><string>${APP_NAME}</string>
    <key>CFBundleExecutable</key><string>${EXEC_NAME}</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundleVersion</key><string>1.0</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

echo "==> ad-hoc 签名"
codesign --force --deep --sign - "$APP_DIR"

echo "==> 完成:$(pwd)/$APP_DIR"
echo "    双击运行,或:open \"$APP_DIR\""
