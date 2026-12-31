#!/usr/bin/env bash
# sisi uninstaller. Keeps ~/.sisi.conf, which holds your credentials.
set -euo pipefail

command -v brew >/dev/null || { echo "✗ Homebrew not found" >&2; exit 1; }
BIN="$(brew --prefix)/bin/sisi"

if [[ -x "$BIN" ]]; then
  "$BIN" disconnect || { echo "✗ Could not disconnect; nothing was removed" >&2; exit 1; }
  rm -f "$BIN"
  echo "✓ Removed $BIN"
fi
rm -rf "$HOME/.sisi"
echo "✓ Removed ~/.sisi/"

[[ -f "$HOME/.sisi.conf" ]] && echo "! Kept your config; remove it with: rm ~/.sisi.conf"
[[ -f /etc/sudoers.d/sisi ]] && echo "! Remove the sudo rule with: sudo rm /etc/sudoers.d/sisi"
exit 0
