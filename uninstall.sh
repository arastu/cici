#!/usr/bin/env bash
# cici uninstaller. Keeps ~/.cici.conf, which holds your credentials.
set -euo pipefail

command -v brew >/dev/null || { echo "✗ Homebrew not found" >&2; exit 1; }
BIN="$(brew --prefix)/bin/cici"

if [[ -x "$BIN" ]]; then
  "$BIN" disconnect || { echo "✗ Could not disconnect; nothing was removed" >&2; exit 1; }
  rm -f "$BIN"
  echo "✓ Removed $BIN"
fi
rm -rf "$HOME/.cici"
echo "✓ Removed ~/.cici/"

[[ -f "$HOME/.cici.conf" ]] && echo "! Kept your config; remove it with: rm ~/.cici.conf"
[[ -f /etc/sudoers.d/cici ]] && echo "! Remove the sudo rule with: sudo rm /etc/sudoers.d/cici"
exit 0
