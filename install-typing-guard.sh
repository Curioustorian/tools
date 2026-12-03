#!/bin/bash
# One-line installer for Typing Guard, used by:
#   curl -fsSL https://curioustorian.github.io/tools/install-typing-guard.sh | bash
# Downloads the readable source from GitHub, then runs the normal installer, which builds it on this Mac.
set -euo pipefail
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
echo "Downloading Typing Guard..."
curl -fsSL "https://github.com/Curioustorian/tools/archive/refs/heads/main.tar.gz" | tar -xz -C "$TMP"
bash "$TMP/tools-main/typing-guard/Install Typing Guard.command"
