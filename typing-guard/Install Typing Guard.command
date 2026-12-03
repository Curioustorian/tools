#!/bin/bash
# Install Typing Guard: builds it on this Mac, puts it in your Applications folder,
# and sets it to start each time you log in. Double-click to run. Safe to run again to update.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
if [ -n "${TYPING_GUARD_APP:-}" ]; then APP="$TYPING_GUARD_APP"
elif [ -w /Applications ]; then APP="/Applications/Typing Guard.app"
else APP="$HOME/Applications/Typing Guard.app"; fi
LABEL="local.typingguard"
AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "Typing Guard installer"
echo

# 1. Apple's free Command Line Tools provide the Swift compiler.
if ! xcode-select -p >/dev/null 2>&1 || ! command -v swiftc >/dev/null 2>&1; then
  echo "This Mac needs Apple's free Command Line Tools first."
  echo "A window from Apple will open. Click Install, wait for it to finish,"
  echo "then double-click this installer again."
  xcode-select --install 2>/dev/null || true
  exit 0
fi

# 2. Build the app.
echo "Building..."
BUILD="$(mktemp -d)"
swiftc -O "$HERE/TypingGuard.swift" -o "$BUILD/TypingGuard"

mkdir -p "$APP/Contents/MacOS"
cp "$BUILD/TypingGuard" "$APP/Contents/MacOS/TypingGuard"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.typingguard</string>
<key>CFBundleName</key><string>Typing Guard</string>
<key>CFBundleExecutable</key><string>TypingGuard</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.1</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1
rm -rf "$BUILD"
echo "Built: $APP"

if [ "${TYPING_GUARD_BUILD_ONLY:-}" = "1" ]; then exit 0; fi

# 3. Start at login, and start now.
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>$APP/Contents/MacOS/TypingGuard</string></array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><true/>
<key>ThrottleInterval</key><integer>10</integer>
</dict></plist>
PLIST
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$AGENT"

# 4. Permission.
echo
echo "Last step, one time only:"
echo "System Settings is opening to Privacy & Security."
echo "Open the list called Accessibility (on macOS 27 and later it is called"
echo "Device Control and Data Access). If Typing Guard is listed, turn it ON."
echo "If it is not listed, click + under the list, choose Typing Guard from"
echo "your Applications folder, and turn it on."
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
echo
echo "Done. Typing Guard runs quietly in the background, with no icon."
echo "To see what it has caught:  open ~/Library/Logs/typing-guard.log"
