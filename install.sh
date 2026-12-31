#!/usr/bin/env bash
# cici installer: OpenConnect from Homebrew plus one script on your PATH.
set -euo pipefail

REPO_URL="https://raw.githubusercontent.com/arastu/cici/main"
die() { echo "✗ $*" >&2; exit 1; }

main() {
  [[ "$(uname)" == "Darwin" ]] || die "cici requires macOS"
  command -v brew >/dev/null || die "Homebrew is required: https://brew.sh"
  command -v python3 >/dev/null || die "python3 is required: brew install python"

  if ! command -v openconnect >/dev/null; then
    echo "→ Installing openconnect"
    brew install openconnect
  fi

  local bin tmp src
  bin="$(brew --prefix)/bin"
  tmp="$(mktemp)"
  src="$(dirname "${BASH_SOURCE[0]:-/nonexistent/x}")/cici"
  if [[ -f "$src" ]]; then
    cp "$src" "$tmp"
  else
    curl -fsSL "$REPO_URL/cici" -o "$tmp" || die "Download failed"
  fi
  install -m 755 "$tmp" "$bin/cici"
  rm -f "$tmp"
  echo "✓ Installed $bin/cici"

  "$bin/cici" setup
  echo
  echo "Next:"
  echo "  nano ~/.cici.conf"
  echo "  cici connect"
}

main "$@"
