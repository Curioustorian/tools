#!/bin/bash
# Uninstall Typing Guard: stops it, removes the login item and the app.
LABEL="local.typingguard"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "/Applications/Typing Guard.app" "$HOME/Applications/Typing Guard.app"
defaults delete "$LABEL" 2>/dev/null || true

echo "Typing Guard is removed."
echo "Optional tidy-up: in System Settings > Privacy & Security > Accessibility"
echo "(Device Control and Data Access on macOS 27 and later),"
echo "select Typing Guard and click the minus button."
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
